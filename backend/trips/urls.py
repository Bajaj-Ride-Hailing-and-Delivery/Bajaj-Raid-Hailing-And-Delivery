from django.urls import path
from . import views

urlpatterns = [
    path('request/', views.create_trip_request, name='create_trip_request'),
    path('available/', views.available_trips_feed, name='available_trips_feed'),
    path('history/', views.get_user_trip_history, name='get_user_trip_history'),
    path('earnings/', views.driver_earnings, name='driver_earnings'),
    path('earnings/enhanced/', views.enhanced_earnings, name='enhanced_earnings'),
    path('history/filtered/', views.filtered_trip_history, name='filtered_trip_history'),
    path('<uuid:trip_id>/', views.get_trip_details, name='get_trip_details'),
    path('<uuid:trip_id>/payment/', views.confirm_trip_payment, name='confirm_trip_payment'),
    path('<uuid:trip_id>/accept/', views.accept_trip, name='accept_trip'),
    path('<uuid:trip_id>/status/', views.update_trip_status, name='update_trip_status'),
    path('<uuid:trip_id>/verify-otp/', views.verify_delivery_otp, name='verify_delivery_otp'),
    path('<uuid:trip_id>/rate/', views.submit_passenger_rating, name='submit_passenger_rating'),
    path('<uuid:trip_id>/recalculate-fare/', views.recalculate_fare, name='recalculate_fare'),
    path(
        '<uuid:trip_id>/fare-adjustment/',
        views.confirm_fare_adjustment,
        name='confirm_fare_adjustment',
    ),
    path('<uuid:trip_id>/chat/', views.trip_chat, name='trip_chat'),
    path('<uuid:trip_id>/cancel/', views.cancel_trip, name='cancel_trip'),
    path('<uuid:trip_id>/receipt/', views.generate_trip_receipt, name='generate_trip_receipt'),
    path('<uuid:trip_id>/sos/', views.trigger_sos_alert, name='trigger_sos_alert'),
    path('admin/kpi-overview/', views.admin_kpi_overview, name='admin_kpi_overview'),
    path('admin/demand-heatmap/', views.admin_demand_heatmap, name='admin_demand_heatmap'),
    path('admin/cancellation-reviews/', views.admin_cancellation_reviews, name='admin_cancellation_reviews'),
    path(
        'admin/cancellation-reviews/<uuid:user_id>/resolve/',
        views.resolve_cancellation_review,
        name='resolve_cancellation_review',
    ),
    path('admin/sos-alerts/', views.admin_sos_alerts, name='admin_sos_alerts'),
    path('admin/trip-logs/', views.admin_trip_logs, name='admin_trip_logs'),
    path('admin/tariff/', views.admin_tariff_management, name='admin_tariff_management'),
    
    # STEP 5: Bid Validation Endpoints
    path('validate-bid/', views.validate_bid, name='validate_bid'),
    path('estimate-fare/', views.estimate_fare, name='estimate_fare'),
    path('bid-range/', views.get_bid_range, name='get_bid_range'),
]
