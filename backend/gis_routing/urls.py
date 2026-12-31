from django.urls import path
from . import views

urlpatterns = [
    path('landmarks/', views.list_landmarks, name='list_landmarks'),
    path('landmarks/nearest/', views.get_nearest_landmarks, name='get_nearest_landmarks'),
    path('landmarks/by-kebele/', views.get_landmarks_by_kebele, name='get_landmarks_by_kebele'),
    path('estimate-fare/', views.estimate_route_fare, name='estimate_route_fare'),
    path('optimize-route/', views.optimize_route, name='optimize_route'),
    path('benchmark-routing/', views.benchmark_routing_algorithm, name='benchmark_routing_algorithm'),
    path('algorithm-comparison/', views.algorithm_comparison, name='algorithm_comparison'),
    path('admin/road-segments/', views.admin_list_road_segments, name='admin_list_road_segments'),
    path('admin/road-segments/create/', views.admin_create_road_segment, name='admin_create_road_segment'),
    path('admin/road-segments/<uuid:segment_id>/update/', views.admin_update_road_segment, name='admin_update_road_segment'),
]
