from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny
from rest_framework.response import Response

@api_view(['GET'])
@permission_classes([AllowAny])
def api_root_welcome(request):
    """Root welcome endpoint for Smart Bajaj Ride-Hailing Backend API."""
    return Response({
        'system': 'Smart Bajaj Ride-Hailing & Delivery System (Debre Markos Town)',
        'institution': 'Debre Markos University - Department of Software Engineering',
        'status': 'Online & Secured with JWT & Role Permissions',
        'database': 'PostgreSQL 15 (smart_bajaj_db)',
        'backend': 'Django 6.1 REST Framework',
        'routing_engine': 'Python Dijkstra Algorithmic Pathfinder',
        'endpoints': {
            'jwt_token_obtain': '/api/auth/token/obtain/',
            'jwt_token_refresh': '/api/auth/token/refresh/',
            'user_registration': '/api/auth/register/',
            'user_login': '/api/auth/login/',
            'driver_doc_upload': '/api/auth/driver/documents/upload/',
            'landmarks_search': '/api/gis/landmarks/?search=Shewa',
            'dijkstra_fare_estimation': '/api/gis/estimate-fare/',
            'dijkstra_routing_benchmark': '/api/gis/benchmark-routing/',
            'trip_request': '/api/trips/request/',
            'trip_history': '/api/trips/history/',
            'digital_trip_receipt': '/api/trips/<uuid:trip_id>/receipt/',
            'admin_kpi_overview': '/api/trips/admin/kpi-overview/',
            'admin_demand_heatmap': '/api/trips/admin/demand-heatmap/',
            'admin_pending_drivers': '/api/auth/admin/pending-drivers/',
            'admin_trip_logs': '/api/trips/admin/trip-logs/',
            'admin_tariff_management': '/api/trips/admin/tariff/',
            'admin_road_segments': '/api/gis/admin/road-segments/',
            'swagger_docs': '/swagger/',
            'django_admin': '/admin/'
        }
    })
