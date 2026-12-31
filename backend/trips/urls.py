from django.urls import path
from . import views
from .reporting import export_admin_report

urlpatterns = [
    path('request/', views.create_trip_request, name='create_trip_request'),
    path('available/', views.available_trips_feed, name='available_trips_feed'),
    path(
        'carpool/<uuid:match_id>/response/',
        views.respond_to_carpool_match,
        name='respond_to_carpool_match',
    ),
    path('history/', views.get_user_trip_history, name='get_user_trip_history'),
    path('earnings/', views.driver_earnings, name='driver_earnings'),
    path('earnings/enhanced/', views.enhanced_earnings, name='enhanced_earnings'),
    path('rewards/status/', views.passenger_reward_status, name='passenger_reward_status'),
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
    path('lost-and-found/', views.lost_and_found_reports, name='lost_and_found_reports'),
    path('admin/kpi-overview/', views.admin_kpi_overview, name='admin_kpi_overview'),
    path(
        'admin/driver-performance/',
        views.admin_driver_performance,
        name='admin_driver_performance',
    ),
    path('admin/audit-logs/', views.admin_activity_audit, name='admin_activity_audit'),
    path('admin/demand-heatmap/', views.admin_demand_heatmap, name='admin_demand_heatmap'),
    path(
        'admin/demand-prediction/',
        views.admin_demand_prediction,
        name='admin_demand_prediction',
    ),
    path('admin/cancellation-reviews/', views.admin_cancellation_reviews, name='admin_cancellation_reviews'),
    path(
        'admin/cancellation-reviews/<uuid:user_id>/resolve/',
        views.resolve_cancellation_review,
        name='resolve_cancellation_review',
    ),
    path('admin/sos-alerts/', views.admin_sos_alerts, name='admin_sos_alerts'),
    path(
        'admin/sos-alerts/<uuid:alert_id>/resolve/',
        views.resolve_sos_alert,
        name='resolve_sos_alert',
    ),
    path(
        'admin/lost-and-found/',
        views.admin_lost_and_found_reports,
        name='admin_lost_and_found_reports',
    ),
    path(
        'admin/lost-and-found/<uuid:report_id>/',
        views.admin_update_lost_and_found_report,
        name='admin_update_lost_and_found_report',
    ),
    path('admin/trip-logs/', views.admin_trip_logs, name='admin_trip_logs'),
    path('admin/reports/export/', export_admin_report, name='admin_reports_export'),
    path('admin/tariff/', views.admin_tariff_management, name='admin_tariff_management'),
    path('admin/promo-codes/', views.admin_promo_codes, name='admin_promo_codes'),
    path(
        'admin/promo-codes/<uuid:promo_id>/',
        views.admin_promo_code_detail,
        name='admin_promo_code_detail',
    ),
    path('admin/reward-settings/', views.admin_reward_settings, name='admin_reward_settings'),
    
    # STEP 5: Bid Validation Endpoints
    path('validate-bid/', views.validate_bid, name='validate_bid'),
    path('estimate-fare/', views.estimate_fare, name='estimate_fare'),
    path('bid-range/', views.get_bid_range, name='get_bid_range'),
]
