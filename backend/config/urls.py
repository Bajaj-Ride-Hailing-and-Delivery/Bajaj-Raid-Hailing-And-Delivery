from django.contrib import admin
from django.urls import path, include
from rest_framework import permissions
from drf_yasg.views import get_schema_view
from drf_yasg import openapi
from .views import api_root_welcome

schema_view = get_schema_view(
    openapi.Info(
        title="Smart Bajaj Ride-Hailing & Delivery System API",
        default_version='v1.0',
        description="Official REST API Documentation for Debre Markos Town (Debre Markos University Software Engineering Capstone Project)",
        contact=openapi.Contact(email="admin@debremarkos.edu.et"),
        license=openapi.License(name="DMU License"),
    ),
    public=True,
    permission_classes=(permissions.AllowAny,),
)

urlpatterns = [
    path('', api_root_welcome, name='api_root_welcome'),
    path('admin/', admin.site.urls),
    path('swagger/', schema_view.with_ui('swagger', cache_timeout=0), name='schema-swagger-ui'),
    path('redoc/', schema_view.with_ui('redoc', cache_timeout=0), name='schema-redoc'),
    path('api/auth/', include('users.urls')),
    path('api/gis/', include('gis_routing.urls')),
    path('api/trips/', include('trips.urls')),
    path('api/notifications/', include('notifications.urls')),  # STEP 3: FCM notifications
]
