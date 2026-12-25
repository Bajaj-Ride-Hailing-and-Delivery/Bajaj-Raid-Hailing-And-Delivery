from django.urls import path
from rest_framework_simplejwt.views import TokenObtainPairView, TokenRefreshView
from . import views

urlpatterns = [
    # Auth
    path('register/', views.register_user, name='register'),
    path('firebase/exchange/', views.firebase_token_exchange, name='firebase_token_exchange'),
    path('login/', views.login_user, name='login'),
    path('token/obtain/', TokenObtainPairView.as_view(), name='token_obtain_pair'),
    path('token/refresh/', TokenRefreshView.as_view(), name='token_refresh'),

    # Profile
    path('profile/', views.user_profile, name='user_profile'),
    path('heartbeat/', views.driver_heartbeat, name='driver_heartbeat'),
    path('favorites/', views.favorite_locations, name='favorite_locations'),
    path('referral/apply/', views.apply_referral_code, name='apply_referral_code'),
    path('referral/status/', views.referral_status, name='referral_status'),

    # Driver
    path('driver/update-location/', views.update_driver_location, name='update_driver_location'),
    path('driver/toggle-online/', views.driver_toggle_online, name='driver_toggle_online'),
    path('driver/documents/upload/', views.upload_driver_document, name='upload_driver_document'),
    path('driver/<uuid:driver_id>/documents/', views.list_driver_documents, name='list_driver_documents'),

    # Admin
    path('admin/create-initial/', views.create_initial_admin, name='create_initial_admin'),
    path('admin/pending-drivers/', views.admin_pending_drivers, name='admin_pending_drivers'),
    path('admin/approve-driver/<uuid:driver_id>/', views.admin_approve_driver, name='admin_approve_driver'),
    path('admin/suspend-driver/<uuid:driver_id>/', views.admin_suspend_driver, name='admin_suspend_driver'),
]
