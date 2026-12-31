from django.urls import path
from rest_framework.permissions import AllowAny
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from drf_yasg.utils import swagger_auto_schema
from . import views

urlpatterns = [
    # Auth
    path('register/', views.register_user, name='register'),
    path('firebase/exchange/', views.firebase_token_exchange, name='firebase_token_exchange'),
    path('login/', views.login_user, name='login'),
    path(
        'token/obtain/',
        swagger_auto_schema(method='post', security=[])(
            TokenObtainPairView.as_view(permission_classes=(AllowAny,)),
        ),
        name='token_obtain_pair',
    ),
    path(
        'token/refresh/',
        swagger_auto_schema(method='post', security=[])(
            TokenRefreshView.as_view(permission_classes=(AllowAny,)),
        ),
        name='token_refresh',
    ),

    # Profile
    path('profile/', views.user_profile, name='user_profile'),
    path('vehicle-types/', views.list_vehicle_types, name='vehicle_types'),
    path('heartbeat/', views.driver_heartbeat, name='driver_heartbeat'),
    path('nearby-drivers/', views.nearby_online_drivers, name='nearby_online_drivers'),
    path('favorites/', views.favorite_locations, name='favorite_locations'),
    path('referral/apply/', views.apply_referral_code, name='apply_referral_code'),
    path('referral/status/', views.referral_status, name='referral_status'),

    # Driver
    path('driver/update-location/', views.update_driver_location, name='update_driver_location'),
    path('driver/toggle-online/', views.driver_toggle_online, name='driver_toggle_online'),
    path('driver/documents/upload/', views.upload_driver_document, name='upload_driver_document'),
    path(
        'driver/documents/<uuid:document_id>/file/',
        views.driver_document_file,
        name='driver_document_file',
    ),
    path('driver/<uuid:driver_id>/documents/', views.list_driver_documents, name='list_driver_documents'),

    # Admin
    path('admin/vehicle-types/', views.admin_vehicle_types, name='admin_vehicle_types'),
    path(
        'admin/vehicle-types/<slug:code>/',
        views.admin_vehicle_type_detail,
        name='admin_vehicle_type_detail',
    ),
    path('admin/pending-drivers/', views.admin_pending_drivers, name='admin_pending_drivers'),
    path('admin/approve-driver/<uuid:driver_id>/', views.admin_approve_driver, name='admin_approve_driver'),
    path('admin/suspend-driver/<uuid:driver_id>/', views.admin_suspend_driver, name='admin_suspend_driver'),
]
