import heapq
import math
from .models import Junction, RoadSegment, Landmark
from trips.models import Tariff

def haversine_distance_meters(lat1, lon1, lat2, lon2):
    """Calculates straight-line distance between two points in meters using Haversine formula."""
    R = 6371000.0  # Earth radius in meters
    phi1 = math.radians(lat1)
    phi2 = math.radians(lat2)
    delta_phi = math.radians(lat2 - lat1)
    delta_lambda = math.radians(lon2 - lon1)

    a = math.sin(delta_phi / 2.0)**2 + math.cos(phi1) * math.cos(phi2) * math.sin(delta_lambda / 2.0)**2
    c = 2.0 * math.atan2(math.sqrt(a), math.sqrt(1.0 - a))
    return R * c


class DijkstraRouter:
    """
    Python implementation of Dijkstra's algorithm operating on PostgreSQL road graph.
    Weighted by road surface type (asphalt, cobblestone, gravel) and condition index (good, damaged, rough, poor).
    Includes one-way road directionality and snap distance travel time calculations.
    """

    def __init__(self):
        self.graph = {}
        self.junctions = {}
        self.last_road_condition = 'unknown'
        self._build_graph()

    def _build_graph(self):
        # Load all junction nodes
        for j in Junction.objects.all():
            self.junctions[j.junction_id] = (j.latitude, j.longitude)
            self.graph[j.junction_id] = []

        # Load all road segment edges
        for seg in RoadSegment.objects.all():
            u = seg.start_junction.junction_id
            v = seg.end_junction.junction_id
            weight = seg.travel_time_seconds
            dist = seg.distance_meters

            # Forward edge
            if u in self.graph:
                self.graph[u].append((v, weight, dist, seg))

            # Reverse edge if bidirectional
            if seg.is_bidirectional and v in self.graph:
                self.graph[v].append((u, weight, dist, seg))

    def snap_to_nearest_junction(self, lat, lng):
        """Finds the nearest road junction node to a given lat/lng coordinate (FR-CORE-05)."""
        if not self.junctions:
            return None, 0.0

        nearest_id = None
        min_dist = float('inf')

        for j_id, (j_lat, j_lng) in self.junctions.items():
            d = haversine_distance_meters(lat, lng, j_lat, j_lng)
            if d < min_dist:
                min_dist = d
                nearest_id = j_id

        return nearest_id, min_dist

    def find_shortest_path(self, start_j_id, end_j_id):
        """
        Executes Dijkstra's algorithm to find minimum travel-time route.
        Returns: (total_time_seconds, total_distance_meters, path_junction_ids)
        """
        if start_j_id not in self.graph or end_j_id not in self.graph:
            return float('inf'), 0.0, []

        distances = {j: float('inf') for j in self.graph}
        distances[start_j_id] = 0.0
        previous = {j: None for j in self.graph}
        edge_dist = {j: 0.0 for j in self.graph}
        edge_segments = {}

        pq = [(0.0, start_j_id)]

        while pq:
            current_time, u = heapq.heappop(pq)

            if u == end_j_id:
                break

            if current_time > distances[u]:
                continue

            for v, weight, dist, seg in self.graph.get(u, []):
                new_time = current_time + weight
                if new_time < distances[v]:
                    distances[v] = new_time
                    previous[v] = u
                    edge_dist[v] = dist
                    edge_segments[v] = seg
                    heapq.heappush(pq, (new_time, v))

        # Reconstruct path
        path = []
        curr = end_j_id
        total_dist = 0.0

        if distances[end_j_id] == float('inf'):
            return float('inf'), 0.0, []

        while curr is not None:
            path.append(curr)
            total_dist += edge_dist[curr]
            curr = previous[curr]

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
        return distances[end_j_id], total_dist, path

    def calculate_route_and_fare(self, pickup_lat, pickup_lng, dropoff_lat, dropoff_lng, is_delivery=False):
        """
        Main routing function:
        1. Snaps pickup & dropoff to nearest junctions.
        2. Computes Dijkstra shortest path.
        3. Adds travel time for snap access distances.
        4. Calculates ETB fare using active Tariff rules (including peak surge).
        """
        start_j, start_snap_dist = self.snap_to_nearest_junction(pickup_lat, pickup_lng)
        end_j, end_snap_dist = self.snap_to_nearest_junction(dropoff_lat, dropoff_lng)

        tariff = Tariff.objects.filter(is_active=True).first() or Tariff()

        # Same junction or missing junction fallback
        if not start_j or not end_j or start_j == end_j:
            direct_dist = haversine_distance_meters(pickup_lat, pickup_lng, dropoff_lat, dropoff_lng)
            dist_km = round(direct_dist / 1000.0, 2)
            est_minutes = round((dist_km / 20.0) * 60.0, 1)

            self.last_road_condition = 'unknown'
            fare_etb, surge_mult = tariff.calculate_fare(
                dist_km,
                is_delivery=is_delivery,
                road_condition='unknown',
                duration_minutes=est_minutes,
            )

            return {
                'distance_km': dist_km,
                'duration_minutes': max(1.0, est_minutes),
                'fare_etb': fare_etb,
                'surge_multiplier': surge_mult,
                'road_condition': self.last_road_condition,
                'routing_method': 'same_junction_local_access' if start_j == end_j else 'straight_line_fallback',
                'path_nodes': [start_j] if start_j else []
            }

        travel_time_sec, road_dist_meters, path_nodes = self.find_shortest_path(start_j, end_j)

        if travel_time_sec == float('inf'):
            direct_dist = haversine_distance_meters(pickup_lat, pickup_lng, dropoff_lat, dropoff_lng)
            dist_km = round(direct_dist / 1000.0, 2)
            est_minutes = round((dist_km / 20.0) * 60.0, 1)
            self.last_road_condition = 'unknown'
            fare_etb, surge_mult = tariff.calculate_fare(
                dist_km,
                is_delivery=is_delivery,
                road_condition='unknown',
                duration_minutes=est_minutes,
            )
            return {
                'distance_km': dist_km,
                'duration_minutes': max(1.0, est_minutes),
                'fare_etb': fare_etb,
                'surge_multiplier': surge_mult,
                'road_condition': self.last_road_condition,
                'routing_method': 'straight_line_fallback',
                'path_nodes': []
            }

        access_speed_m_per_s = (15.0 * 1000.0) / 3600.0
        access_time_sec = (start_snap_dist + end_snap_dist) / access_speed_m_per_s

        total_dist_meters = road_dist_meters + start_snap_dist + end_snap_dist
        total_time_sec = travel_time_sec + access_time_sec

        dist_km = round(total_dist_meters / 1000.0, 2)
        est_minutes = round(total_time_sec / 60.0, 1)

        fare_etb, surge_mult = tariff.calculate_fare(
            dist_km,
            is_delivery=is_delivery,
            road_condition=self.last_road_condition,
            duration_minutes=est_minutes,
        )

        return {
            'distance_km': dist_km,
            'duration_minutes': max(1.0, est_minutes),
            'fare_etb': fare_etb,
            'surge_multiplier': surge_mult,
            'road_condition': self.last_road_condition,
            'routing_method': 'dijkstra_road_network',
            'path_nodes': path_nodes
        }
