from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import AllowAny
from rest_framework.response import Response
from django.contrib.auth import get_user_model
from django.conf import settings

User = get_user_model()


@api_view(['POST'])
@permission_classes([AllowAny])
def create_initial_admin(request):
    """
    One-time endpoint to create initial admin user.
    Remove this after first use for security.
    """
    # Security check - only allow if no superuser exists
    if User.objects.filter(is_superuser=True).exists():
        return Response({
            'error': 'Admin user already exists. This endpoint is disabled for security.'
        }, status=400)
    
    username = 'admin'
    email = 'admin@bajaj.com'
    password = 'BajajAdmin2024!'
    
    try:
        user = User.objects.create_superuser(
            username=username,
            email=email,
            password=password
        )
        return Response({
            'success': True,
            'message': 'Admin user created successfully',
            'username': username,
            'password': password,
            'admin_url': f'{request.scheme}://{request.get_host()}/admin/',
            'warning': 'CHANGE THIS PASSWORD IMMEDIATELY after first login!'
        })
    except Exception as e:
        return Response({
            'error': str(e)
        }, status=500)
