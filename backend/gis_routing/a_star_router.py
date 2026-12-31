import heapq

from .models import Junction, RoadSegment
from .routing_engine import haversine_distance_meters
from trips.models import Tariff


class AStarRouter:
    def __init__(self):
        self.graph = {}
        self.junctions = {}
        self.max_speed_kmh = 40.0
        self.last_road_condition = 'unknown'
        self._build_graph()

    def _build_graph(self):
        for junction in Junction.objects.all():
            self.junctions[junction.junction_id] = (junction.latitude, junction.longitude)
            self.graph[junction.junction_id] = []
        segments = list(RoadSegment.objects.select_related('road_class').all())
        if segments:
            self.max_speed_kmh = max(segment.estimated_speed_kmh for segment in segments)
        for segment in segments:
            start = segment.start_junction.junction_id
            end = segment.end_junction.junction_id
            edge = (end, segment.travel_time_seconds, segment.distance_meters, segment)
            self.graph[start].append(edge)
            if segment.is_bidirectional:
                self.graph[end].append((start, segment.travel_time_seconds, segment.distance_meters, segment))

    def heuristic(self, node_a, node_b):
        lat_a, lng_a = self.junctions[node_a]
        lat_b, lng_b = self.junctions[node_b]
        return (
            haversine_distance_meters(lat_a, lng_a, lat_b, lng_b)
            / 1000.0
            * 60.0
            / self.max_speed_kmh
        )

    def snap_to_nearest_junction(self, lat, lng):
        nearest = None
        min_distance = float('inf')
        for junction_id, (junction_lat, junction_lng) in self.junctions.items():
            distance = haversine_distance_meters(lat, lng, junction_lat, junction_lng)
            if distance < min_distance:
                min_distance = distance
                nearest = junction_id
        return nearest, min_distance

    def find_shortest_path(self, start, goal):
        if start not in self.graph or goal not in self.graph:
            return float('inf'), 0.0, []

        g_score = {start: 0.0}
        came_from = {}
        edge_distance = {}
        edge_segments = {}
        open_set = [(self.heuristic(start, goal), 0.0, start)]

        while open_set:
            _, current_cost, current = heapq.heappop(open_set)
            if current_cost != g_score[current]:
                continue
            if current == goal:
                path = []
                distance = 0.0
                cursor = goal
                while cursor is not None:
                    path.append(cursor)
                    distance += edge_distance.get(cursor, 0.0)
                    cursor = came_from.get(cursor)
                path.reverse()
                condition_rank = {'good': 0, 'damaged': 1, 'rough': 2, 'poor': 3}
                path_conditions = [
                    edge_segments[node].condition_index
                    for node in path[1:]
                    if node in edge_segments
                ]
                self.last_road_condition = max(
                    path_conditions,
                    key=lambda value: condition_rank.get(value, 0),
                    default='unknown',
                )
                return current_cost, distance, path

            for neighbor, weight_seconds, distance_meters, segment in self.graph[current]:
                tentative = current_cost + weight_seconds
                if tentative < g_score.get(neighbor, float('inf')):
                    came_from[neighbor] = current
                    edge_distance[neighbor] = distance_meters
                    edge_segments[neighbor] = segment
                    g_score[neighbor] = tentative
                    f_score = tentative + self.heuristic(neighbor, goal)
                    heapq.heappush(open_set, (f_score, tentative, neighbor))

        return float('inf'), 0.0, []

    def calculate_route_and_fare(self, pickup_lat, pickup_lng, dropoff_lat, dropoff_lng, is_delivery=False):
        start, start_snap = self.snap_to_nearest_junction(pickup_lat, pickup_lng)
        end, end_snap = self.snap_to_nearest_junction(dropoff_lat, dropoff_lng)
        tariff = Tariff.objects.filter(is_active=True).first() or Tariff()
        if not start or not end or start == end:
            direct_meters = haversine_distance_meters(pickup_lat, pickup_lng, dropoff_lat, dropoff_lng)
            distance_km = round(direct_meters / 1000.0, 2)
            duration_minutes = max(1.0, round((distance_km / 20.0) * 60.0, 1))
            self.last_road_condition = 'unknown'
            fare, surge = tariff.calculate_fare(
                distance_km,
                is_delivery=is_delivery,
                road_condition='unknown',
                duration_minutes=duration_minutes,
            )
            return {'distance_km': distance_km, 'duration_minutes': duration_minutes, 'fare_etb': fare, 'surge_multiplier': surge, 'road_condition': self.last_road_condition, 'routing_method': 'fallback', 'path_nodes': [start] if start else []}

        travel_seconds, road_meters, path = self.find_shortest_path(start, end)
        if travel_seconds == float('inf'):
            direct_meters = haversine_distance_meters(pickup_lat, pickup_lng, dropoff_lat, dropoff_lng)
            distance_km = round(direct_meters / 1000.0, 2)
            duration_minutes = max(1.0, round((distance_km / 20.0) * 60.0, 1))
            self.last_road_condition = 'unknown'
            fare, surge = tariff.calculate_fare(
                distance_km,
                is_delivery=is_delivery,
                road_condition='unknown',
                duration_minutes=duration_minutes,
            )
            return {'distance_km': distance_km, 'duration_minutes': duration_minutes, 'fare_etb': fare, 'surge_multiplier': surge, 'road_condition': self.last_road_condition, 'routing_method': 'fallback', 'path_nodes': []}

        access_speed_mps = 15.0 * 1000.0 / 3600.0
        access_seconds = (start_snap + end_snap) / access_speed_mps
        total_meters = road_meters + start_snap + end_snap
        distance_km = round(total_meters / 1000.0, 2)
        duration_minutes = max(1.0, round((travel_seconds + access_seconds) / 60.0, 1))
        fare, surge = tariff.calculate_fare(
            distance_km,
            is_delivery=is_delivery,
            road_condition=self.last_road_condition,
            duration_minutes=duration_minutes,
        )
        return {'distance_km': distance_km, 'duration_minutes': duration_minutes, 'fare_etb': fare, 'surge_multiplier': surge, 'road_condition': self.last_road_condition, 'routing_method': 'astar_road_network', 'path_nodes': path}
