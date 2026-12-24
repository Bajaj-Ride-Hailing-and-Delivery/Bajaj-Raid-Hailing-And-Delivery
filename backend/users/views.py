from rest_framework.decorators import api_view, permission_classes, parser_classes
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.parsers import MultiPartParser, FormParser
from rest_framework.response import Response
from rest_framework import status
from rest_framework_simplejwt.tokens import RefreshToken
from django.db.models import Q
import os
from PIL import Image

from .models import User, DriverProfile, DriverDocument
from .serializers import UserSerializer, DriverProfileSerializer, DriverDocumentSerializer, DriverLocationUpdateSerializer
from .permissions import IsAdminRole, IsDriverRole, IsOwnerDriver

ALLOWED_DOC_EXTENSIONS = ['.jpg', '.jpeg', '.png', '.pdf']
MAX_FILE_SIZE_BYTES = 5 * 1024 * 1024  # 5 MB


@api_view(['POST'])
@permission_classes([AllowAny])
def register_user(request):
    """
    Registers a new Passenger or Driver user and returns JWT Bearer tokens.
    Strict Security: Reject self-registration as admin role, enforce password and driver dossier fields.
    """
    username = request.data.get('username') or request.data.get('phone_number')
    password = request.data.get('password')
    phone = request.data.get('phone_number') or username
    full_name = request.data.get('full_name', '').strip()
    role = request.data.get('role', 'passenger').lower()

    if not username or not full_name:
        return Response({'error': 'Username/phone_number and full_name are required.'}, status=status.HTTP_400_BAD_REQUEST)

    if not password or len(password) < 6:
        return Response({'error': 'A valid password of at least 6 characters is required.'}, status=status.HTTP_400_BAD_REQUEST)

    # Security: Public registration must only allow passenger and driver roles
    if role not in ['passenger', 'driver']:
        return Response({'error': 'Public registration is only allowed for passenger and driver roles.'}, status=status.HTTP_400_BAD_REQUEST)

    # Security: Driver registration must provide real registration details
    if role == 'driver':
        license_num = request.data.get('license_number', '').strip()
        kebele_id_num = request.data.get('kebele_id_number', '').strip()
        vehicle_plate = request.data.get('vehicle_plate', '').strip()
        bajaj_model = request.data.get('bajaj_model', '').strip()

        if not (license_num and kebele_id_num and vehicle_plate and bajaj_model):
            return Response({'error': 'Driver registration requires valid license_number, kebele_id_number, vehicle_plate, and bajaj_model.'}, status=status.HTTP_400_BAD_REQUEST)

        # Check for fake placeholder default strings
        if 'DL-TEMP' in license_num or 'K-01-999' in kebele_id_num:
            return Response({'error': 'Placeholder registration strings are not accepted. Valid driver details required.'}, status=status.HTTP_400_BAD_REQUEST)

    if User.objects.filter(username=username).exists():
        return Response({'error': 'User with this phone number or username already exists.'}, status=status.HTTP_400_BAD_REQUEST)

    if User.objects.filter(phone_number=phone).exists():
        return Response({'error': 'User with this phone number already exists.'}, status=status.HTTP_400_BAD_REQUEST)

    user = User.objects.create_user(
        username=username,
        password=password,
        phone_number=phone,
        full_name=full_name,
        role=role
    )

    driver_profile_data = None
    if role == 'driver':
        driver = DriverProfile.objects.create(
            user=user,
            full_name=full_name,
            phone_number=phone,
            license_number=license_num,
            kebele_id_number=kebele_id_num,
            vehicle_plate=vehicle_plate,
            bajaj_model=bajaj_model,
            kebele=request.data.get('kebele', 'Kebele 01'),
            status='pending'  # Must remain pending until admin approval
        )
        driver_profile_data = DriverProfileSerializer(driver, context={'request': request}).data

    # Generate JWT Bearer Token
    refresh = RefreshToken.for_user(user)

    return Response({
        'message': 'Registration successful.',
        'user': UserSerializer(user, context={'request': request}).data,
        'driver_profile': driver_profile_data,
        'tokens': {
            'refresh': str(refresh),
            'access': str(refresh.access_token),
        }
    }, status=status.HTTP_201_CREATED)


@api_view(['POST'])
@permission_classes([AllowAny])
def login_user(request):
    """
    Logs in a user via phone_number or username and password, returning JWT Bearer tokens.
    Uses generic invalid credentials error message for security.
    """
    login_id = request.data.get('username') or request.data.get('phone_number')
    password = request.data.get('password')

    if not login_id or not password:
        return Response({'error': 'Invalid credentials.'}, status=status.HTTP_401_UNAUTHORIZED)

    user = User.objects.filter(Q(username=login_id) | Q(phone_number=login_id)).first()

    if not user or not user.check_password(password):
        return Response({'error': 'Invalid credentials.'}, status=status.HTTP_401_UNAUTHORIZED)

    driver_profile_data = None
    if hasattr(user, 'driver_profile'):
        driver_profile_data = DriverProfileSerializer(user.driver_profile, context={'request': request}).data

    # Generate JWT Bearer Token
    refresh = RefreshToken.for_user(user)

    return Response({
        'message': 'Login successful.',
        'user': UserSerializer(user, context={'request': request}).data,
        'driver_profile': driver_profile_data,
        'tokens': {
            'refresh': str(refresh),
            'access': str(refresh.access_token),
        }
    }, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
def update_driver_location(request):
    """
    Updates live driver location and online availability (Protected: Approved Driver Only).
    Validates boolean and coordinate parameters via DriverLocationUpdateSerializer.
    """
    serializer = DriverLocationUpdateSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)

    data = serializer.validated_data

    try:
        driver = request.user.driver_profile

        # Enforce Driver Approval: Unapproved or rejected drivers cannot become online
        if driver.status != 'approved':
            return Response({'error': 'Unapproved or rejected driver accounts cannot become online or update location.'}, status=status.HTTP_403_FORBIDDEN)

        if 'latitude' in data and 'longitude' in data:
            driver.current_latitude = data['latitude']
            driver.current_longitude = data['longitude']

        driver.is_online = data['is_online']
        driver.save()
        return Response({'message': 'Location updated.', 'is_online': driver.is_online}, status=status.HTTP_200_OK)
    except Exception:
        return Response({'error': 'Driver profile not associated with authenticated user.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
@parser_classes([MultiPartParser, FormParser])
def upload_driver_document(request):
    """Uploads driver dossier document file with strict file content & size validation (Protected: Driver Only)."""
    doc_type = request.data.get('doc_type')
    doc_file = request.FILES.get('document_file')

    if not doc_type or not doc_file:
        return Response({'error': 'doc_type and document_file are required.'}, status=status.HTTP_400_BAD_REQUEST)

    if doc_type not in ['kebele_id', 'driving_license', 'vehicle_libre', 'selfie']:
        return Response({'error': 'Invalid doc_type choice.'}, status=status.HTTP_400_BAD_REQUEST)

    # Validate File Extension
    ext = os.path.splitext(doc_file.name)[1].lower()
    if ext not in ALLOWED_DOC_EXTENSIONS:
        return Response({'error': f'Unsupported file extension {ext}. Allowed: .jpg, .jpeg, .png, .pdf'}, status=status.HTTP_400_BAD_REQUEST)

    # Validate File Size
    if doc_file.size > MAX_FILE_SIZE_BYTES:
        return Response({'error': 'File size exceeds 5 MB limit.'}, status=status.HTTP_400_BAD_REQUEST)

    # Validate Actual File Content (Pillow image check or PDF header check)
    if ext in ['.jpg', '.jpeg', '.png']:
        try:
            doc_file.seek(0)
            img = Image.open(doc_file)
            img.verify()
            doc_file.seek(0)
        except Exception:
            return Response({'error': 'Invalid or corrupted image file content.'}, status=status.HTTP_400_BAD_REQUEST)
    elif ext == '.pdf':
        doc_file.seek(0)
        header = doc_file.read(5)
        doc_file.seek(0)
        if header != b'%PDF-':
            return Response({'error': 'Invalid PDF file content.'}, status=status.HTTP_400_BAD_REQUEST)

    try:
        driver = request.user.driver_profile
        doc = DriverDocument.objects.create(
            driver=driver,
            doc_type=doc_type,
            document_file=doc_file
        )
        return Response({
            'message': f'Document {doc_type} uploaded successfully.',
            'document': DriverDocumentSerializer(doc).data
        }, status=status.HTTP_201_CREATED)
    except Exception:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def list_driver_documents(request, driver_id):
    """
    Lists uploaded dossier documents for a driver.
    Privacy Protection: Admins can view any driver's documents; Drivers can view ONLY their own.
    """
    try:
        driver = DriverProfile.objects.get(id=driver_id)

        # Security Privacy Check
        is_admin = (request.user.role == 'admin' or request.user.is_staff)
        is_owner = (hasattr(request.user, 'driver_profile') and request.user.driver_profile == driver)

        if not (is_admin or is_owner):
            return Response({'error': 'Unauthorized. You cannot view another user\'s private documents.'}, status=status.HTTP_403_FORBIDDEN)

        docs = driver.documents.all()
        serializer = DriverDocumentSerializer(docs, many=True)
        return Response(serializer.data, status=status.HTTP_200_OK)
    except DriverProfile.DoesNotExist:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_pending_drivers(request):
    """Returns all pending driver registration dossiers for admin review (Protected: Admin Only)."""
    pending = DriverProfile.objects.filter(status='pending').order_by('-created_at')
    serializer = DriverProfileSerializer(pending, many=True, context={'request': request})
    return Response(serializer.data, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_approve_driver(request, driver_id):
    """Approves or rejects a driver registration application (Protected: Admin Only)."""
    action = request.data.get('action')  # 'approve' or 'reject'
    reason = request.data.get('rejection_reason', '')

    try:
        driver = DriverProfile.objects.get(id=driver_id)
        if action == 'approve':
            driver.status = 'approved'
            driver.rejection_reason = None
        elif action == 'reject':
            driver.status = 'rejected'
            driver.rejection_reason = reason
        else:
            return Response({'error': 'Action must be "approve" or "reject".'}, status=status.HTTP_400_BAD_REQUEST)

        driver.save()

        return Response({
            'message': f'Driver application {driver.status}.',
            'driver': DriverProfileSerializer(driver, context={'request': request}).data
        }, status=status.HTTP_200_OK)
    except DriverProfile.DoesNotExist:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsAdminRole])
def admin_suspend_driver(request, driver_id):
    """Suspends or reinstates an active driver (Protected: Admin Only)."""
    action = request.data.get('action')  # 'suspend' or 'reinstate'
    reason = request.data.get('reason', '').strip()

    try:
        driver = DriverProfile.objects.get(id=driver_id)

        if action == 'suspend':
            if not reason:
                return Response({'error': 'A suspension reason is required.'}, status=status.HTTP_400_BAD_REQUEST)
            driver.status = 'suspended'
            driver.rejection_reason = reason
            driver.is_online = False
        elif action == 'reinstate':
            driver.status = 'approved'
            driver.rejection_reason = None
        else:
            return Response({'error': 'Action must be "suspend" or "reinstate".'}, status=status.HTTP_400_BAD_REQUEST)

        driver.save()
        return Response({
            'message': f'Driver {action}d successfully.',
            'driver': DriverProfileSerializer(driver, context={'request': request}).data
        }, status=status.HTTP_200_OK)
    except DriverProfile.DoesNotExist:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)


@api_view(['GET', 'PUT'])
@permission_classes([IsAuthenticated])
def user_profile(request):
    """Gets or updates the authenticated user's profile (Protected: All roles)."""
    user = request.user

    if request.method == 'GET':
        data = {
            'id': str(user.id),
            'username': user.username,
            'full_name': user.full_name,
            'phone_number': user.phone_number,
            'emergency_contact': user.emergency_contact,
            'role': user.role,
            'is_approved': user.is_approved,
        }
        if hasattr(user, 'driver_profile'):
            data['driver_profile'] = DriverProfileSerializer(
                user.driver_profile, context={'request': request}
            ).data
        return Response(data, status=status.HTTP_200_OK)

    elif request.method == 'PUT':
        if 'full_name' in request.data:
            user.full_name = request.data['full_name'].strip()
        if 'emergency_contact' in request.data:
            user.emergency_contact = request.data['emergency_contact'].strip()
        if 'fcm_token' in request.data:
            user.fcm_token = request.data['fcm_token'].strip()
        user.save()
        return Response({'message': 'Profile updated successfully.'}, status=status.HTTP_200_OK)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
def driver_toggle_online(request):
    """Toggles driver online/offline availability (Protected: Approved Driver Only)."""
    try:
        driver = request.user.driver_profile
    except Exception:
        return Response({'error': 'Driver profile not found.'}, status=status.HTTP_404_NOT_FOUND)

    if driver.status not in ('approved',):
        return Response(
            {'error': 'Only approved drivers can go online.'},
            status=status.HTTP_403_FORBIDDEN
        )

    is_online = request.data.get('is_online')
    if is_online is None:
        # Toggle if no value given
        driver.is_online = not driver.is_online
    else:
        driver.is_online = bool(is_online)

    # Also update FCM token if provided
    if 'fcm_token' in request.data:
        driver.fcm_token = request.data['fcm_token']

    driver.save()
    return Response({
        'message': f'Driver is now {"online" if driver.is_online else "offline"}.',
        'is_online': driver.is_online
    }, status=status.HTTP_200_OK)
