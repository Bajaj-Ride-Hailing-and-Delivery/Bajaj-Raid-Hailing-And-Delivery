from django.utils import timezone

from .a_star_router import AStarRouter
from .models import Junction, RoadSegment
from .routing_engine import DijkstraRouter, haversine_distance_meters


class AIRouteOptimizer:
    """
    Deterministic, multi-objective route optimizer for this project.

    It combines Dijkstra and A* candidates, road condition/surface quality,
    travel distance, and time-of-day congestion estimates. The implementation
    needs no external AI or paid API and always falls back to a shortest route
    when optimization data is unavailable.
    """

    def __init__(self):
        self.dijkstra = DijkstraRouter()
        self.astar = AStarRouter()

    def _is_peak_hour(self, departure_time=None):
        local_time = (
            timezone.localtime(departure_time)
            if departure_time is not None
            else timezone.localtime(timezone.now())
        )
        hour = local_time.hour
        return (
            7 <= hour < 9
            or 12 <= hour < 14
            or 17 <= hour < 19
        )

    def _path_quality(self, path_nodes):
        if not path_nodes or len(path_nodes) < 2:
            return 1.0, 'unknown'

        segments_by_pair = {}
        for segment in RoadSegment.objects.select_related(
            'road_class',
        ).all():
            segments_by_pair[(segment.start_junction_id, segment.end_junction_id)] = segment
            if segment.is_bidirectional:
                segments_by_pair[(segment.end_junction_id, segment.start_junction_id)] = segment
        segment_scores = []
        condition_names = []
        for start_id, end_id in zip(path_nodes, path_nodes[1:]):
            segment = segments_by_pair.get((start_id, end_id))
            if segment is None:
                continue
            condition_score = {
                'good': 1.0,
                'damaged': 0.80,
                'rough': 0.60,
                'poor': 0.40,
            }.get(segment.condition_index, 0.70)
            surface_score = {
                'asphalt': 1.0,
                'cobblestone': 0.82,
                'gravel': 0.65,
            }.get(segment.surface_type, 0.70)
            segment_scores.append(condition_score * surface_score)
            condition_names.append(segment.condition_index)

        if not segment_scores:
            return 1.0, 'road_graph'

        quality = sum(segment_scores) / len(segment_scores)
        if 'poor' in condition_names:
            quality_label = 'poor-road-avoidance'
        elif 'rough' in condition_names:
            quality_label = 'rough-road-aware'
        else:
            quality_label = 'good-road-preference'
        return quality, quality_label

    def _candidate_score(
        self,
        candidate,
        peak_hour,
        goal,
    ):
        distance_km = max(float(candidate['distance_km']), 0.1)
        duration_minutes = max(float(candidate['duration_minutes']), 1.0)
        path_nodes = candidate.get('path_nodes') or []
        quality, quality_label = self._path_quality(path_nodes)

        congestion_factor = 1.18 if peak_hour else 1.0
        adjusted_duration = duration_minutes * congestion_factor
        if goal == 'distance':
            score = (
                distance_km * 0.75
                + adjusted_duration * 0.25
                - quality * 2.0
            )
        elif goal == 'time':
            score = (
                adjusted_duration * 0.75
                + distance_km * 0.25
                - quality * 1.5
            )
        else:
            score = (
                adjusted_duration * 0.55
                + distance_km * 0.35
                - quality * 2.0
            )
        return score, adjusted_duration, quality, quality_label

    def optimize(
        self,
        pickup_lat,
        pickup_lng,
        dropoff_lat,
        dropoff_lng,
        is_delivery=False,
        goal='balanced',
        departure_time=None,
    ):
        if goal not in ('balanced', 'time', 'distance'):
            goal = 'balanced'

        dijkstra = self.dijkstra.calculate_route_and_fare(
            pickup_lat,
            pickup_lng,
            dropoff_lat,
            dropoff_lng,
            is_delivery=is_delivery,
        )
        astar = self.astar.calculate_route_and_fare(
            pickup_lat,
            pickup_lng,
            dropoff_lat,
            dropoff_lng,
            is_delivery=is_delivery,
        )

        candidates = []
        seen = set()
        for name, candidate in (
            ('dijkstra', dijkstra),
            ('astar', astar),
        ):
            signature = (
                round(candidate['distance_km'], 2),
                round(candidate['duration_minutes'], 1),
                tuple(candidate.get('path_nodes') or []),
            )
            if signature not in seen:
                seen.add(signature)
                candidates.append((name, candidate))

        peak_hour = self._is_peak_hour(departure_time)
        ranked = []
        for name, candidate in candidates:
            score, adjusted_duration, quality, quality_label = (
                self._candidate_score(candidate, peak_hour, goal)
            )
            ranked.append({
                'name': name,
                'candidate': candidate,
                'score': score,
                'adjusted_duration_minutes': adjusted_duration,
                'road_quality': quality,
                'road_quality_label': quality_label,
            })

        ranked.sort(key=lambda item: item['score'])
        chosen = ranked[0]
        candidate = dict(chosen['candidate'])
        candidate['routing_method'] = 'ai_optimized'
        candidate['optimizer'] = {
            'goal': goal,
            'peak_hour_applied': peak_hour,
            'selected_candidate': chosen['name'],
            'road_quality': round(chosen['road_quality'], 3),
            'road_quality_label': chosen['road_quality_label'],
            'adjusted_duration_minutes': round(
                chosen['adjusted_duration_minutes'],
                1,
            ),
            'reason': (
                'Selected the route with the best balance of travel time, '
                'distance, and road quality for the current conditions.'
            ),
            'alternatives_compared': len(ranked),
            'model_type': 'deterministic_multi_objective',
        }
        return candidate

    def calculate_route_and_fare(
        self,
        pickup_lat,
        pickup_lng,
        dropoff_lat,
        dropoff_lng,
        is_delivery=False,
        goal='balanced',
        departure_time=None,
    ):
        return self.optimize(
            pickup_lat=pickup_lat,
            pickup_lng=pickup_lng,
            dropoff_lat=dropoff_lat,
            dropoff_lng=dropoff_lng,
            is_delivery=is_delivery,
            goal=goal,
            departure_time=departure_time,
        )
