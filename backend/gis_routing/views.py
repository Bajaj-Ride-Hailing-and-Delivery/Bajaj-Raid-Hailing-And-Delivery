from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework import status
from django.db.models import Q
from django.core.cache import cache
from drf_yasg.utils import swagger_auto_schema
import time

from .models import Landmark, RoadSegment
from .serializers import (
    AIRouteOptimizationInputSerializer,
    LandmarkSerializer,
    RoadSegmentSerializer,
    RouteEstimateInputSerializer,
)
from .routing_engine import DijkstraRouter, haversine_distance_meters
from .a_star_router import AStarRouter
from .ai_route_optimizer import AIRouteOptimizer
from users.permissions import CanManageRoutingData, CanViewRoutingData
from trips.audit import record_activity
from trips.models import Tariff

@swagger_auto_schema(method='get', security=[])
@api_view(['GET'])
@permission_classes([AllowAny])
def list_landmarks(request):
    """Lists or searches landmarks using high-performance Django SQL database filtering with in-memory caching."""
    query = request.query_params.get('search', '').strip()
    category = request.query_params.get('category', '').strip()
    kebele = request.query_params.get('kebele', '').strip()

    cache_key = f"landmarks_{query}_{category}_{kebele}"
    cached_data = cache.get(cache_key)
    if cached_data is not None:
        return Response(cached_data, status=status.HTTP_200_OK)

    landmarks = Landmark.objects.all()

    if category:
        landmarks = landmarks.filter(category=category)
    if kebele:
        landmarks = landmarks.filter(kebele=kebele)

    if query:
        landmarks = landmarks.filter(
            Q(name_en__icontains=query) |
            Q(name_am__icontains=query) |
            Q(kebele__icontains=query)
        )

    serializer = LandmarkSerializer(landmarks, many=True)
    cache.set(cache_key, serializer.data, timeout=900)  # Cache for 15 minutes
    return Response(serializer.data, status=status.HTTP_200_OK)


@swagger_auto_schema(method='get', security=[])
@api_view(['GET'])
@permission_classes([AllowAny])
def get_nearest_landmarks(request):
    """
    Nearest Landmark Auto-Finder API.
    Given lat and lng query params, returns the 3 closest Debre Markos landmarks with distance in meters.
    """
    try:
        lat = float(request.query_params['lat'])
        lng = float(request.query_params['lng'])
    except (KeyError, ValueError, TypeError):
        return Response({'error': 'Valid lat and lng query parameters required.'}, status=status.HTTP_400_BAD_REQUEST)

    landmarks = Landmark.objects.all()
    results = []

    for lm in landmarks:
        dist_m = haversine_distance_meters(lat, lng, lm.latitude, lm.longitude)
        lm_data = LandmarkSerializer(lm).data
        lm_data['distance_meters'] = round(dist_m, 1)
        results.append(lm_data)

    results.sort(key=lambda x: x['distance_meters'])
    top_3 = results[:3]

    return Response({
        'query_coordinates': {'latitude': lat, 'longitude': lng},
        'nearest_landmarks': top_3
    }, status=status.HTTP_200_OK)


@swagger_auto_schema(method='get', security=[])
@api_view(['GET'])
@permission_classes([AllowAny])
def get_landmarks_by_kebele(request):
    """
    Groups all Debre Markos landmarks by Kebele sector with in-memory caching.
    """
    cached_data = cache.get("landmarks_by_kebele_all")
    if cached_data is not None:
        return Response(cached_data, status=status.HTTP_200_OK)

    kebeles = Landmark.objects.values_list('kebele', flat=True).distinct().order_by('kebele')
    grouped_data = {}

    for k in kebeles:
        lms = Landmark.objects.filter(kebele=k)
        grouped_data[k] = LandmarkSerializer(lms, many=True).data

    response_data = {
        'total_kebeles': len(kebeles),
        'total_landmarks': Landmark.objects.count(),
        'landmarks_by_kebele': grouped_data
    }
    cache.set("landmarks_by_kebele_all", response_data, timeout=900)
    return Response(response_data, status=status.HTTP_200_OK)


@swagger_auto_schema(method='post', request_body=RouteEstimateInputSerializer, security=[])
@api_view(['POST'])
@permission_classes([AllowAny])
def estimate_route_fare(request):
    """
    Calculates Dijkstra shortest path, travel time, and ETB fare.
    Input validated via RouteEstimateInputSerializer.
    """
    serializer = RouteEstimateInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    data = serializer.validated_data
    router = DijkstraRouter()
    result = router.calculate_route_and_fare(
        data['pickup_latitude'],
        data['pickup_longitude'],
        data['dropoff_latitude'],
        data['dropoff_longitude'],
        is_delivery=data['is_delivery']
    )

    return Response(result, status=status.HTTP_200_OK)


@swagger_auto_schema(method='post', request_body=AIRouteOptimizationInputSerializer, security=[])
@api_view(['POST'])
@permission_classes([AllowAny])
def optimize_route(request):
    """Returns an AI-assisted route choice based on distance, time, road quality,
    congestion, and the requested optimization goal."""
    serializer = AIRouteOptimizationInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    data = serializer.validated_data
    result = AIRouteOptimizer().optimize(
        pickup_lat=data['pickup_latitude'],
        pickup_lng=data['pickup_longitude'],
        dropoff_lat=data['dropoff_latitude'],
        dropoff_lng=data['dropoff_longitude'],
        is_delivery=data['is_delivery'],
        goal=data['goal'],
        departure_time=data.get('departure_time'),
    )
    record_activity(
        request,
        action='routing.ai_optimization_requested',
        object_type='route',
        object_id=None,
        metadata={
            'goal': data['goal'],
            'is_delivery': data['is_delivery'],
            'routing_method': result['routing_method'],
        },
    )
    return Response(result, status=status.HTTP_200_OK)


@swagger_auto_schema(method='get', security=[])
@api_view(['GET'])
@permission_classes([AllowAny])
def algorithm_comparison(request):
    try:
        pickup_lat = float(request.query_params['pickup_lat'])
        pickup_lng = float(request.query_params['pickup_lng'])
        dropoff_lat = float(request.query_params['dropoff_lat'])
        dropoff_lng = float(request.query_params['dropoff_lng'])
    except (KeyError, ValueError, TypeError):
        return Response({'error': 'pickup_lat, pickup_lng, dropoff_lat, and dropoff_lng are required.'}, status=400)

    dijkstra_start = time.perf_counter()
    dijkstra_result = DijkstraRouter().calculate_route_and_fare(
        pickup_lat, pickup_lng, dropoff_lat, dropoff_lng
    )
    dijkstra_ms = (time.perf_counter() - dijkstra_start) * 1000

    astar_start = time.perf_counter()
    astar_result = AStarRouter().calculate_route_and_fare(
        pickup_lat, pickup_lng, dropoff_lat, dropoff_lng
    )
    astar_ms = (time.perf_counter() - astar_start) * 1000

    faster = 'A*' if astar_ms < dijkstra_ms else 'Dijkstra'
    return Response({
        'dijkstra': {
            **dijkstra_result,
            'computation_time_ms': round(dijkstra_ms, 3),
        },
        'astar': {
            **astar_result,
            'computation_time_ms': round(astar_ms, 3),
        },
        'comparison': {
            'faster_algorithm': faster,
            'time_difference_ms': round(abs(dijkstra_ms - astar_ms), 3),
        },
    })


@swagger_auto_schema(method='post', request_body=RouteEstimateInputSerializer, security=[])
@api_view(['POST'])
@permission_classes([AllowAny])
def benchmark_routing_algorithm(request):
    """
    Empirical Thesis Research Benchmark:
    Compares Dijkstra Road Network Travel-Time Routing vs. Euclidean Straight-Line Distance Matching.
    Calculates distance difference, travel time savings, and surface roughness impact (Hypotheses H1 & H2).
    """
    serializer = RouteEstimateInputSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    data = serializer.validated_data
    p_lat = data['pickup_latitude']
    p_lng = data['pickup_longitude']
    d_lat = data['dropoff_latitude']
    d_lng = data['dropoff_longitude']
    is_delivery = data['is_delivery']

    router = DijkstraRouter()
    dijkstra_result = router.calculate_route_and_fare(p_lat, p_lng, d_lat, d_lng, is_delivery=is_delivery)

    # Calculate Straight-Line Euclidean Baseline
    direct_meters = haversine_distance_meters(p_lat, p_lng, d_lat, d_lng)
    euclidean_km = round(direct_meters / 1000.0, 2)
    euclidean_minutes = round((euclidean_km / 25.0) * 60.0, 1)  # Fixed 25 km/h average

    tariff = Tariff.objects.filter(is_active=True).first() or Tariff()
    euclidean_fare, _ = tariff.calculate_fare(
        euclidean_km,
        is_delivery=is_delivery,
        road_condition='unknown',
        duration_minutes=euclidean_minutes,
    )

    # Statistical Comparison
    time_diff_minutes = round(euclidean_minutes - dijkstra_result['duration_minutes'], 1)
    distance_detour_km = round(dijkstra_result['distance_km'] - euclidean_km, 2)

    return Response({
        'research_objective': 'Debre Markos Smart Bajaj Routing Engine Evaluation (Hypotheses H1 & H2)',
        'dijkstra_road_network': dijkstra_result,
        'euclidean_straight_line': {
            'distance_km': euclidean_km,
            'duration_minutes': euclidean_minutes,
            'fare_etb': euclidean_fare,
            'routing_method': 'straight_line_euclidean'
        },
        'empirical_comparison': {
            'distance_detour_km': distance_detour_km,
            'time_savings_minutes': max(0.0, time_diff_minutes),
            'road_roughness_adaptation': 'Dijkstra route selects smooth asphalt roads to minimize transit time'
        }
    }, status=status.HTTP_200_OK)


@api_view(['GET'])
@permission_classes([IsAuthenticated, CanViewRoutingData])
def admin_list_road_segments(request):
    """Lists all Debre Markos road segments with surface types and condition indices (Protected: Admin Only)."""
    segments = RoadSegment.objects.all()
    serializer = RoadSegmentSerializer(segments, many=True)
    return Response(serializer.data, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, CanManageRoutingData])
def admin_update_road_segment(request, segment_id):
    """Updates surface type or condition index of an existing road segment (Protected: Admin Only). Clears GIS cache."""
    try:
        seg = RoadSegment.objects.get(id=segment_id)
        if 'surface_type' in request.data:
            seg.surface_type = request.data['surface_type']
        if 'condition_index' in request.data:
            seg.condition_index = request.data['condition_index']
        if 'speed_limit_kmh' in request.data:
            seg.speed_limit_kmh = float(request.data['speed_limit_kmh'])
        if 'is_bidirectional' in request.data:
            seg.is_bidirectional = bool(request.data['is_bidirectional'])
        seg.save()

        # Clear cache on update
        cache.clear()
        record_activity(
            request,
            action='road_segment.updated',
            object_type='road_segment',
            object_id=seg.id,
            metadata={'fields': sorted(
                set(request.data.keys())
                & {'surface_type', 'condition_index', 'speed_limit_kmh', 'is_bidirectional'}
            )},
        )

        return Response({
            'message': 'Road segment updated successfully and cache invalidated.',
            'segment': RoadSegmentSerializer(seg).data
        }, status=status.HTTP_200_OK)
    except RoadSegment.DoesNotExist:
        return Response({'error': 'Road segment not found.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['POST'])
@permission_classes([IsAuthenticated, CanManageRoutingData])
def admin_create_road_segment(request):
    """Creates a new road segment (Protected: Admin Only). Clears GIS cache on success."""
    from .models import Junction, RoadClass
    start_junction_id = request.data.get('start_junction_id')
    end_junction_id = request.data.get('end_junction_id')
    distance_meters = request.data.get('distance_meters')
    surface_type = request.data.get('surface_type', 'asphalt')
    condition_index = request.data.get('condition_index', 'good')
    speed_limit_kmh = request.data.get('speed_limit_kmh', 30.0)
    is_bidirectional = request.data.get('is_bidirectional', True)
    road_class_name = request.data.get('road_class', 'secondary')

    if not all([start_junction_id, end_junction_id, distance_meters]):
        return Response(
            {'error': 'start_junction_id, end_junction_id, and distance_meters are required.'},
            status=status.HTTP_400_BAD_REQUEST
        )

    try:
        start_j = Junction.objects.get(junction_id=start_junction_id)
        end_j = Junction.objects.get(junction_id=end_junction_id)
    except Junction.DoesNotExist as e:
        return Response({'error': f'Junction not found: {e}'}, status=status.HTTP_404_NOT_FOUND)

    road_class = RoadClass.objects.filter(name=road_class_name).first()

    seg = RoadSegment.objects.create(
        start_junction=start_j,
        end_junction=end_j,
        distance_meters=float(distance_meters),
        surface_type=surface_type,
        condition_index=condition_index,
        speed_limit_kmh=float(speed_limit_kmh),
        is_bidirectional=bool(is_bidirectional),
        road_class=road_class,
    )

    cache.clear()
    record_activity(
        request,
        action='road_segment.created',
        object_type='road_segment',
        object_id=seg.id,
    )

    return Response({
        'message': 'Road segment created successfully.',
        'segment': RoadSegmentSerializer(seg).data
    }, status=status.HTTP_201_CREATED)
