from datetime import date, timedelta
from urllib.parse import unquote, urlparse
from django.contrib.auth import authenticate, get_user_model
from django.core.exceptions import ValidationError
from django.core.validators import validate_email
from django.db import IntegrityError, transaction
from django.db.models import Q
from django.http import FileResponse
from django.shortcuts import get_object_or_404
from django.urls import reverse
from django.utils import timezone
from decimal import Decimal
from firebase_admin import auth as firebase_auth
from firebase_admin.exceptions import FirebaseError
from PIL import Image, UnidentifiedImageError
from rest_framework.decorators import api_view, permission_classes, parser_classes
from rest_framework.parsers import FormParser, JSONParser, MultiPartParser
from rest_framework.permissions import AllowAny, IsAuthenticated
from rest_framework.response import Response
from rest_framework_simplejwt.tokens import RefreshToken
from drf_yasg.utils import swagger_auto_schema

from .models import (
    DriverDocument,
    DriverProfile,
    FavoriteLocation,
    User,
    VehicleType,
    WalletTransaction,
)
from .permissions import (
    CanManageDriverFleet,
    IsDriverRole,
    IsNotTemporarilyBlocked,
    IsPassengerRole,
    has_admin_permission,
)
from trips.audit import record_activity
from .serializers import (
    DriverDocumentSerializer,
    DriverLocationUpdateSerializer,
    DriverProfileSerializer,
    UserSerializer,
    VehicleTypeSerializer,
)

User = get_user_model()

DRIVER_IMAGE_FIELDS = (
    ('profile_photo', 'profile_photo', 'profile'),
    ('kebele_id_front', 'kebele_id', 'front'),
    ('kebele_id_back', 'kebele_id', 'back'),
    ('selfie_with_kebele_id', 'selfie', 'selfie'),
    ('driving_license_front', 'driving_license', 'front'),
    ('driving_license_back', 'driving_license', 'back'),
    ('vehicle_photo', 'vehicle_photo', 'vehicle'),
    ('vehicle_libre_front', 'vehicle_libre', 'front'),
    ('vehicle_libre_back', 'vehicle_libre', 'back'),
)
MAX_DRIVER_IMAGE_SIZE = 8 * 1024 * 1024


def _tokens_for_user(user):
    refresh = RefreshToken.for_user(user)
    return {'access': str(refresh.access_token), 'refresh': str(refresh)}


def _is_owned_firebase_storage_url(user, value):
    parsed = urlparse(str(value))
    if parsed.scheme != 'https' or parsed.hostname != 'firebasestorage.googleapis.com':
        return False
    object_path = unquote(parsed.path.rsplit('/o/', 1)[-1])
    return bool(
        user.firebase_uid
        and object_path.startswith(f'{user.firebase_uid}/')
        and parsed.query
    )


def _validate_driver_image(upload):
    if upload.size > MAX_DRIVER_IMAGE_SIZE:
        return 'Each driver image must be 8 MB or smaller.'
    try:
        image = Image.open(upload)
        if image.format not in {'JPEG', 'PNG', 'WEBP'}:
            return 'Driver images must be JPEG, PNG, or WebP.'
        if image.width * image.height > 20_000_000:
            return 'Driver images must be no larger than 20 megapixels.'
        image.verify()
        upload.seek(0)
    except (UnidentifiedImageError, OSError, Image.DecompressionBombError):
        return 'The uploaded file is not a valid image.'
    return None


@api_view(['GET'])
@permission_classes([AllowAny])
def list_vehicle_types(request):
    vehicle_types = VehicleType.objects.filter(is_active=True)
    return Response(VehicleTypeSerializer(vehicle_types, many=True).data)


@api_view(['GET', 'POST'])
@permission_classes([IsAuthenticated, CanManageDriverFleet])
def admin_vehicle_types(request):
    if request.method == 'GET':
        vehicle_types = VehicleType.objects.all()
        return Response(VehicleTypeSerializer(vehicle_types, many=True).data)

    serializer = VehicleTypeSerializer(data=request.data)
    if not serializer.is_valid():
        return Response(serializer.errors, status=400)
    vehicle_type = serializer.save(is_supported=False)
    record_activity(
        request,
        action='vehicle_type.created',
        object_type='vehicle_type',
        object_id=vehicle_type.code,
    )
    return Response(VehicleTypeSerializer(vehicle_type).data, status=201)


@api_view(['PATCH', 'DELETE'])
@permission_classes([IsAuthenticated, CanManageDriverFleet])
def admin_vehicle_type_detail(request, code):
    vehicle_type = VehicleType.objects.filter(code=code).first()
    if vehicle_type is None:
        return Response({'error': 'Vehicle type not found.'}, status=404)

    if request.method == 'PATCH':
        if (
            vehicle_type.code == 'bajaj'
            and request.data.get('is_active') is False
        ):
            return Response(
                {'error': 'The supported Bajaj option cannot be deactivated.'},
                status=400,
            )
        serializer = VehicleTypeSerializer(
            vehicle_type,
            data=request.data,
            partial=True,
        )
        if not serializer.is_valid():
            return Response(serializer.errors, status=400)
        vehicle_type = serializer.save()
        record_activity(
            request,
            action='vehicle_type.updated',
            object_type='vehicle_type',
            object_id=vehicle_type.code,
        )
        return Response(VehicleTypeSerializer(vehicle_type).data)

    if vehicle_type.code == 'bajaj':
        return Response(
            {'error': 'The supported Bajaj option cannot be removed.'},
            status=400,
        )
    vehicle_type.is_active = False
    vehicle_type.save(update_fields=['is_active'])
    record_activity(
        request,
        action='vehicle_type.deactivated',
        object_type='vehicle_type',
        object_id=vehicle_type.code,
    )
    return Response({'message': 'Vehicle type deactivated.'})


@swagger_auto_schema(method='post', security=[])
@api_view(['POST'])
@permission_classes([AllowAny])
def firebase_token_exchange(request):
    id_token = request.data.get('id_token')
    requested_role = request.data.get('role', 'passenger')
    if not id_token or requested_role not in ('passenger', 'driver'):
        return Response({'error': 'A Firebase ID token and valid passenger/driver role are required.'}, status=400)

    try:
        identity = firebase_auth.verify_id_token(id_token)
    except ValueError:
        return Response({'error': 'Firebase authentication is not configured on the server.'}, status=503)
    except FirebaseError:
        return Response({'error': 'Firebase ID token is invalid or expired.'}, status=401)

    firebase_uid = identity.get('uid')
    phone_number = identity.get('phone_number')
    email = identity.get('email')
    if not firebase_uid:
        return Response({'error': 'Firebase token does not contain a user identity.'}, status=401)

    try:
        with transaction.atomic():
            user = User.objects.filter(firebase_uid=firebase_uid).first()
            if user is None:
                identity_filter = Q()
                if phone_number:
                    identity_filter |= Q(phone_number=phone_number)
                if email and identity.get('email_verified'):
                    identity_filter |= Q(email__iexact=email)
                if identity_filter:
                    user = User.objects.filter(identity_filter, firebase_uid__isnull=True).first()

            if user is not None and user.role != requested_role:
                return Response({'error': 'This Firebase account is already registered for another role.'}, status=403)

            if user is None:
                user = User(
                    username=f'firebase_{firebase_uid}',
                    firebase_uid=firebase_uid,
                    phone_number=phone_number,
                    email=email or '',
                    full_name=identity.get('name', ''),
                    role=requested_role,
                    is_approved=(requested_role == 'passenger'),
                )
                user.set_unusable_password()
                user.save()
                if requested_role == 'driver':
                    DriverProfile.objects.create(
                        user=user,
                        full_name=user.full_name or user.username,
                        phone_number=phone_number or '',
                        license_number='',
                        kebele_id_number='',
                        vehicle_plate='',
                        status='pending',
                    )

            if user.firebase_uid is None:
                user.firebase_uid = firebase_uid
                user.save(update_fields=['firebase_uid'])
            if not user.referral_code:
                user.generate_referral_code()
    except IntegrityError:
        return Response({'error': 'Firebase identity conflicts with an existing account.'}, status=409)

    if not user.is_active:
        return Response({'error': 'This account is inactive.'}, status=403)
    if user.is_temporarily_blocked and user.block_until and user.block_until > timezone.now():
        return Response({
            'error': 'Account temporarily blocked due to excessive cancellations.',
            'blocked_until': user.block_until,
        }, status=403)

    return Response({
        'user': UserSerializer(user, context={'request': request}).data,
        'tokens': _tokens_for_user(user),
    })


@swagger_auto_schema(method='post', security=[])
@api_view(['POST'])
@permission_classes([AllowAny])
@parser_classes([JSONParser, FormParser, MultiPartParser])
def register_user(request):
    data = request.data
    role = data.get('role', 'passenger')
    if role not in ('passenger', 'driver'):
        return Response({'error': 'Public registration is limited to passenger or driver accounts.'}, status=400)

    username = str(data.get('username', '')).strip()
    phone_number = str(data.get('phone_number', '')).strip()
    password = str(data.get('password', ''))
    full_name = str(data.get('full_name', '')).strip()
    email = str(data.get('email', '')).strip()
    if not username or not password or not phone_number:
        return Response({'error': 'username, phone_number, and password are required.'}, status=400)

    vehicle_type = None
    vehicle_production_year = None
    driver_images = []
    if role == 'driver':
        vehicle_code = str(data.get('vehicle_type', 'bajaj')).strip().lower()
        vehicle_type = VehicleType.objects.filter(
            code=vehicle_code,
            is_active=True,
        ).first()
        if vehicle_type is None:
            return Response({'error': 'Select an active vehicle type.'}, status=400)
        if not vehicle_type.is_supported:
            return Response({
                'error': 'This vehicle type is future work and is not available now.',
                'code': 'vehicle_type_future_unavailable',
            }, status=400)
        raw_production_year = data.get('vehicle_production_year')
        if raw_production_year not in (None, ''):
            try:
                vehicle_production_year = int(raw_production_year)
            except (TypeError, ValueError):
                return Response(
                    {'error': 'vehicle_production_year must be a valid year.'},
                    status=400,
                )
            if not 1900 <= vehicle_production_year <= date.today().year + 1:
                return Response(
                    {'error': 'vehicle_production_year is outside the valid range.'},
                    status=400,
                )
        provided_image_fields = set(request.FILES.keys())
        expected_image_fields = {field[0] for field in DRIVER_IMAGE_FIELDS}
        if request.content_type.startswith('multipart/') or provided_image_fields:
            missing_image_fields = expected_image_fields - provided_image_fields
            unexpected_image_fields = provided_image_fields - expected_image_fields
            if missing_image_fields or unexpected_image_fields:
                return Response(
                    {
                        'error': 'Provide the complete supported driver image set.',
                        'missing_fields': sorted(missing_image_fields),
                        'unexpected_fields': sorted(unexpected_image_fields),
                    },
                    status=400,
                )
            for field_name, doc_type, document_label in DRIVER_IMAGE_FIELDS:
                upload = request.FILES[field_name]
                image_error = _validate_driver_image(upload)
                if image_error:
                    return Response({'error': f'{field_name}: {image_error}'}, status=400)
                driver_images.append((upload, doc_type, document_label))

    try:
        with transaction.atomic():
            user = User.objects.create_user(
                username=username,
                password=password,
                phone_number=phone_number,
                email=email,
                full_name=full_name,
                role=role,
                is_approved=(role == 'passenger'),
            )
            if role == 'passenger':
                user.generate_referral_code()
            else:
                profile = DriverProfile.objects.create(
                    user=user,
                    full_name=full_name,
                    phone_number=phone_number,
                    license_number=str(data.get('license_number', '')).strip(),
                    kebele_id_number=str(data.get('kebele_id_number', '')).strip(),
                    vehicle_plate=str(data.get('vehicle_plate', '')).strip(),
                    bajaj_model=str(data.get('bajaj_model', 'Bajaj RE')).strip(),
                    vehicle_color=str(data.get('vehicle_color', '')).strip(),
                    vehicle_production_year=vehicle_production_year,
                    kebele=str(data.get('kebele', 'Kebele 01')).strip(),
                    vehicle_type=vehicle_type,
                    status='pending',
                )
                for upload, doc_type, document_label in driver_images:
                    document = DriverDocument.objects.create(
                        driver=profile,
                        doc_type=doc_type,
                        document_label=document_label,
                        document_file=upload,
                    )
                    if doc_type == 'profile_photo':
                        profile.profile_photo_url = request.build_absolute_uri(
                            reverse(
                                'driver_document_file',
                                kwargs={'document_id': document.pk},
                            ),
                        )
                    elif doc_type == 'vehicle_photo':
                        profile.vehicle_photo_url = request.build_absolute_uri(
                            reverse(
                                'driver_document_file',
                                kwargs={'document_id': document.pk},
                            ),
                        )
                profile.save(update_fields=['profile_photo_url', 'vehicle_photo_url'])
                user.generate_referral_code()
    except IntegrityError:
        return Response({'error': 'Username or phone number is already registered.'}, status=400)

    response_user = UserSerializer(user, context={'request': request}).data
    response_user['phone_number'] = user.phone_number or ''
    response_user['email'] = user.email or ''
    if role == 'driver':
        response_user['driver_profile'] = DriverProfileSerializer(
            user.driver_profile,
            context={'request': request},
        ).data
    return Response({
        'message': 'Registration successful.',
        'user': response_user,
        'tokens': _tokens_for_user(user),
    }, status=201)


@swagger_auto_schema(method='post', security=[])
@api_view(['POST'])
@permission_classes([AllowAny])
def login_user(request):
    username = str(request.data.get('username', request.data.get('email', ''))).strip()
    password = str(request.data.get('password', ''))
    user = authenticate(username=username, password=password)
    if user is None and username:
        account = User.objects.filter(
            Q(email__iexact=username) | Q(phone_number=username),
        ).first()
        if account:
            user = authenticate(username=account.username, password=password)
    if not user:
        return Response({'error': 'Invalid username or password.'}, status=401)
    if not user.is_active:
        return Response({'error': 'This account is inactive.'}, status=403)
    if user.is_temporarily_blocked and user.block_until and user.block_until > timezone.now():
        return Response({
            'error': 'Account temporarily blocked.',
            'blocked_until': user.block_until,
        }, status=403)
    response_user = UserSerializer(user, context={'request': request}).data
    response_user['phone_number'] = user.phone_number or ''
    response_user['email'] = user.email or ''
    if user.role == 'driver' and hasattr(user, 'driver_profile'):
        response_user['driver_profile'] = DriverProfileSerializer(
            user.driver_profile,
            context={'request': request},
        ).data
    return Response({
        'message': 'Login successful.',
        'user': response_user,
        'tokens': _tokens_for_user(user),
    })


@api_view(['GET', 'PUT', 'PATCH'])
@permission_classes([IsAuthenticated])
def user_profile(request):
    user = request.user
    if request.method == 'GET':
        data = UserSerializer(user, context={'request': request}).data
        if hasattr(user, 'driver_profile'):
            data['driver_profile'] = DriverProfileSerializer(
                user.driver_profile,
                context={'request': request},
            ).data
        return Response(data)

    profile = None
    profile_data = request.data.get('driver_profile')
    if user.role == 'driver' and isinstance(profile_data, dict):
        profile = getattr(user, 'driver_profile', None)
        if profile is None:
            return Response({'error': 'Driver profile not found.'}, status=404)
        maintenance_fields = {
            'last_oil_change_date',
            'vehicle_inspection_expiry',
            'insurance_renewal_date',
        }
        if (
            profile.status not in ('pending', 'rejected')
            and not set(profile_data).issubset(maintenance_fields)
        ):
            return Response(
                {'error': 'Approved drivers can only update maintenance dates.'},
                status=403,
            )

    profile_updates = {}
    if profile is not None:
        mapping = {
            'full_name': 'full_name',
            'license_number': 'license_number',
            'kebele_id_number': 'kebele_id_number',
            'address': 'address',
            'vehicle_plate': 'vehicle_plate',
            'vehicle_plate_number': 'vehicle_plate',
            'vehicle_model': 'bajaj_model',
            'bajaj_model': 'bajaj_model',
            'vehicle_color': 'vehicle_color',
            'profile_photo_url': 'profile_photo_url',
            'vehicle_photo_url': 'vehicle_photo_url',
            'kebele': 'kebele',
            'fcm_token': 'fcm_token',
            'last_oil_change_date': 'last_oil_change_date',
            'vehicle_inspection_expiry': 'vehicle_inspection_expiry',
            'insurance_renewal_date': 'insurance_renewal_date',
        }
        for key, field in mapping.items():
            if key in profile_data:
                value = str(profile_data[key]).strip()
                if not value:
                    return Response({'error': f'{key} cannot be blank.'}, status=400)
                if key.endswith('_url') and not _is_owned_firebase_storage_url(user, value):
                    return Response(
                        {'error': f'{key} must be a Firebase Storage URL owned by this account.'},
                        status=400,
                    )
                profile_updates[field] = value

        if 'date_of_birth' in profile_data:
            try:
                profile_updates['date_of_birth'] = date.fromisoformat(
                    str(profile_data['date_of_birth']).strip(),
                )
            except ValueError:
                return Response(
                    {'error': 'date_of_birth must be a valid YYYY-MM-DD date.'},
                    status=400,
                )

        if 'vehicle_production_year' in profile_data:
            try:
                production_year = int(profile_data['vehicle_production_year'])
            except (TypeError, ValueError):
                return Response(
                    {'error': 'vehicle_production_year must be a valid year.'},
                    status=400,
                )
            if not 1900 <= production_year <= date.today().year + 1:
                return Response(
                    {'error': 'vehicle_production_year is outside the valid range.'},
                    status=400,
                )
            profile_updates['vehicle_production_year'] = production_year

        if 'vehicle_type' in profile_data:
            vehicle_type = VehicleType.objects.filter(
                code=str(profile_data['vehicle_type']).strip().lower(),
                is_active=True,
            ).first()
            if vehicle_type is None:
                return Response({'error': 'Select an active vehicle type.'}, status=400)
            if not vehicle_type.is_supported:
                return Response({
                    'error': 'This vehicle type is future work and is not available now.',
                    'code': 'vehicle_type_future_unavailable',
                }, status=400)
            profile_updates['vehicle_type'] = vehicle_type

    user_updates = []
    if 'full_name' in request.data:
        user.full_name = str(request.data['full_name']).strip()
        user_updates.append('full_name')
    if 'email' in request.data:
        email = str(request.data['email']).strip()
        try:
            validate_email(email)
        except ValidationError:
            return Response({'error': 'Enter a valid email address.'}, status=400)
        user.email = email
        user_updates.append('email')
    if 'emergency_contact' in request.data:
        user.emergency_contact = str(request.data['emergency_contact']).strip()
        user_updates.append('emergency_contact')
    if 'fcm_token' in request.data:
        user.fcm_token = str(request.data['fcm_token']).strip()
        user_updates.append('fcm_token')
    if profile is not None and 'full_name' in profile_updates:
        user.full_name = profile_updates['full_name']
        user_updates.append('full_name')
    if user_updates:
        user.save(update_fields=list(dict.fromkeys(user_updates)))

    if profile_updates:
        for field, value in profile_updates.items():
            setattr(profile, field, value)
        profile.save(update_fields=list(profile_updates))

    data = UserSerializer(user, context={'request': request}).data
    if hasattr(user, 'driver_profile'):
        data['driver_profile'] = DriverProfileSerializer(user.driver_profile, context={'request': request}).data
    return Response(data)


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
def update_driver_location(request):
    serializer = DriverLocationUpdateSerializer(data=request.data)
    serializer.is_valid(raise_exception=True)
    try:
        profile = request.user.driver_profile
    except DriverProfile.DoesNotExist:
        return Response({'error': 'Driver profile not found.'}, status=404)
    if profile.status != 'approved':
        return Response({'error': 'Only approved drivers can update location.'}, status=403)

    profile.last_seen_at = timezone.now()
    if 'latitude' in serializer.validated_data:
        profile.current_latitude = serializer.validated_data['latitude']
    if 'longitude' in serializer.validated_data:
        profile.current_longitude = serializer.validated_data['longitude']
    profile.is_online = serializer.validated_data['is_online']
    profile.save(update_fields=['last_seen_at', 'current_latitude', 'current_longitude', 'is_online'])
    return Response({
        'message': 'Driver location and status updated.',
        'profile': DriverProfileSerializer(profile, context={'request': request}).data,
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole, IsNotTemporarilyBlocked])
def driver_toggle_online(request):
    is_online = request.data.get('is_online')
    if not isinstance(is_online, bool):
        return Response({'error': 'is_online must be true or false.'}, status=400)
    profile = request.user.driver_profile
    if profile.status != 'approved':
        return Response({'error': 'Only approved drivers can go online.'}, status=403)
    profile.is_online = is_online
    profile.last_seen_at = timezone.now()
    profile.save(update_fields=['is_online', 'last_seen_at'])
    return Response({'message': 'Driver status updated.', 'is_online': profile.is_online})


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
@parser_classes([MultiPartParser, FormParser, JSONParser])
def upload_driver_document(request):
    doc_type = request.data.get('doc_type')
    document_file = request.FILES.get('document_file')
    document_url = str(request.data.get('document_url', '')).strip()
    document_label = str(request.data.get('document_label', '')).strip()
    allowed = {choice[0] for choice in DriverDocument.DOC_TYPES}
    if doc_type not in allowed:
        return Response({'error': 'Invalid document type.'}, status=400)
    if bool(document_file) == bool(document_url):
        return Response(
            {'error': 'Provide exactly one of document_file or document_url.'},
            status=400,
        )
    if document_file:
        image_error = _validate_driver_image(document_file)
        if image_error:
            return Response({'error': image_error}, status=400)
    if document_url and not _is_owned_firebase_storage_url(request.user, document_url):
        return Response(
            {'error': 'document_url must be a Firebase Storage URL owned by this account.'},
            status=400,
        )
    if len(document_label) > 40:
        return Response({'error': 'document_label must be 40 characters or fewer.'}, status=400)
    profile = request.user.driver_profile
    document = (
        DriverDocument.objects.filter(
            driver=profile,
            doc_type=doc_type,
            document_label=document_label,
        )
        .order_by('uploaded_at')
        .first()
    )
    if document is None:
        document = DriverDocument(driver=profile, doc_type=doc_type)
    document.document_file = document_file or ''
    document.document_url = document_url
    document.document_label = document_label
    document.save()
    if document_file:
        file_url = request.build_absolute_uri(
            reverse('driver_document_file', kwargs={'document_id': document.pk}),
        )
        if doc_type == 'profile_photo':
            profile.profile_photo_url = file_url
            profile.save(update_fields=['profile_photo_url'])
        elif doc_type == 'vehicle_photo':
            profile.vehicle_photo_url = file_url
            profile.save(update_fields=['vehicle_photo_url'])
    return Response(
        DriverDocumentSerializer(document, context={'request': request}).data,
        status=201,
    )


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def list_driver_documents(request, driver_id):
    profile = DriverProfile.objects.filter(id=driver_id).first()
    if not profile:
        return Response({'error': 'Driver profile not found.'}, status=404)
    is_admin = has_admin_permission(request.user, 'trips.manage_driver_fleet')
    if not is_admin and getattr(request.user, 'driver_profile', None) != profile:
        return Response({'error': 'Unauthorized.'}, status=403)
    return Response(
        DriverDocumentSerializer(
            profile.documents.all(),
            many=True,
            context={'request': request},
        ).data,
    )


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def driver_document_file(request, document_id):
    document = get_object_or_404(
        DriverDocument.objects.select_related('driver__user'),
        pk=document_id,
    )
    is_owner = document.driver.user_id == request.user.id
    is_admin = has_admin_permission(request.user, 'trips.manage_driver_fleet')
    if not is_owner and not is_admin:
        return Response({'error': 'Unauthorized.'}, status=403)
    if not document.document_file:
        return Response({'error': 'Document file not found.'}, status=404)

    image_content_types = {
        'JPEG': 'image/jpeg',
        'PNG': 'image/png',
        'WEBP': 'image/webp',
    }
    with document.document_file.open('rb') as uploaded_file:
        try:
            image_format = Image.open(uploaded_file).format
        except (UnidentifiedImageError, OSError, Image.DecompressionBombError):
            image_format = None
    content_type = image_content_types.get(image_format)
    response = FileResponse(
        document.document_file.open('rb'),
        as_attachment=content_type is None,
        filename=document.document_file.name.rsplit('/', 1)[-1],
        content_type=content_type or 'application/octet-stream',
    )
    response['X-Content-Type-Options'] = 'nosniff'
    return response


@api_view(['GET'])
@permission_classes([IsAuthenticated, CanManageDriverFleet])
def admin_pending_drivers(request):
    drivers = DriverProfile.objects.filter(status='pending').order_by('-created_at')
    return Response({
        'pending_drivers': DriverProfileSerializer(
            drivers,
            many=True,
            context={'request': request},
        ).data,
        'count': drivers.count(),
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated, CanManageDriverFleet])
def admin_approve_driver(request, driver_id):
    profile = DriverProfile.objects.filter(id=driver_id).first()
    if not profile:
        return Response({'error': 'Driver profile not found.'}, status=404)
    action = request.data.get('action', 'approve')
    if action == 'approve':
        profile.status = 'approved'
        profile.rejection_reason = None
        profile.user.is_approved = True
    elif action == 'reject':
        profile.status = 'rejected'
        profile.rejection_reason = str(request.data.get('rejection_reason', 'Documents incomplete')).strip()
        profile.user.is_approved = False
    else:
        return Response({'error': 'action must be approve or reject.'}, status=400)
    profile.save()
    profile.user.save(update_fields=['is_approved'])
    record_activity(
        request,
        action='driver.approved' if action == 'approve' else 'driver.rejected',
        object_type='driver',
        object_id=profile.id,
    )
    return Response({
        'message': f'Driver {action}d successfully.',
        'profile': DriverProfileSerializer(profile, context={'request': request}).data,
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated, CanManageDriverFleet])
def admin_suspend_driver(request, driver_id):
    profile = DriverProfile.objects.filter(id=driver_id).first()
    if not profile:
        return Response({'error': 'Driver profile not found.'}, status=404)
    profile.status = 'suspended'
    profile.is_online = False
    profile.rejection_reason = str(request.data.get('reason', 'Administrative suspension')).strip()
    profile.save(update_fields=['status', 'is_online', 'rejection_reason'])
    profile.user.is_approved = False
    profile.user.save(update_fields=['is_approved'])
    record_activity(
        request,
        action='driver.suspended',
        object_type='driver',
        object_id=profile.id,
    )
    return Response({
        'message': 'Driver suspended.',
        'profile': DriverProfileSerializer(profile, context={'request': request}).data,
    })


@api_view(['POST'])
@permission_classes([IsAuthenticated, IsDriverRole])
def driver_heartbeat(request):
    profile = request.user.driver_profile
    if profile.status != 'approved':
        return Response({'error': 'Only approved drivers can send heartbeat.'}, status=403)
    heartbeat_data = {
        'is_online': request.data.get('is_online', profile.is_online),
    }
    if 'latitude' in request.data:
        heartbeat_data['latitude'] = request.data['latitude']
    if 'longitude' in request.data:
        heartbeat_data['longitude'] = request.data['longitude']
    serializer = DriverLocationUpdateSerializer(data=heartbeat_data)
    serializer.is_valid(raise_exception=True)
    profile.last_seen_at = timezone.now()
    profile.is_online = serializer.validated_data['is_online']
    if 'latitude' in serializer.validated_data:
        profile.current_latitude = serializer.validated_data['latitude']
    if 'longitude' in serializer.validated_data:
        profile.current_longitude = serializer.validated_data['longitude']
    profile.save()
    return Response({'status': 'heartbeat received', 'last_seen_at': profile.last_seen_at})


@api_view(['GET'])
@permission_classes([IsAuthenticated, IsPassengerRole])
def nearby_online_drivers(request):
    cutoff = timezone.now() - timedelta(minutes=5)
    drivers = DriverProfile.objects.filter(
        status='approved',
        is_online=True,
        last_seen_at__gte=cutoff,
        current_latitude__isnull=False,
        current_longitude__isnull=False,
    ).select_related('user').order_by('id')
    return Response([
        {
            'id': str(driver.id),
            'name': driver.full_name or driver.user.full_name or driver.user.username,
            'latitude': driver.current_latitude,
            'longitude': driver.current_longitude,
            'plate_number': driver.vehicle_plate,
        }
        for driver in drivers
    ])


@api_view(['GET', 'POST', 'DELETE'])
@permission_classes([IsAuthenticated])
def favorite_locations(request):
    if request.method == 'GET':
        favorites = FavoriteLocation.objects.filter(user=request.user).order_by('-created_at')
        return Response([{
            'id': str(item.id),
            'nickname': item.nickname,
            'landmark_name': item.landmark_name,
            'latitude': item.latitude,
            'longitude': item.longitude,
        } for item in favorites])

    if request.method == 'POST':
        nickname = str(request.data.get('nickname', '')).strip()
        landmark_name = str(request.data.get('landmark_name', '')).strip()
        latitude = request.data.get('latitude')
        longitude = request.data.get('longitude')
        if not nickname or not landmark_name or latitude is None or longitude is None:
            return Response({'error': 'nickname, landmark_name, latitude, and longitude are required.'}, status=400)
        try:
            latitude = float(latitude)
            longitude = float(longitude)
            if not 10.0 <= latitude <= 10.6 or not 37.5 <= longitude <= 38.0:
                return Response({'error': 'Favorite coordinates must be within Debre Markos.'}, status=400)
            favorite = FavoriteLocation.objects.create(
                user=request.user,
                nickname=nickname,
                landmark_name=landmark_name,
                latitude=latitude,
                longitude=longitude,
            )
        except IntegrityError:
            return Response({'error': 'A favorite with this nickname already exists.'}, status=400)
        return Response({'message': 'Favorite location added.', 'id': str(favorite.id)}, status=201)

    favorite_id = request.query_params.get('id')
    deleted, _ = FavoriteLocation.objects.filter(user=request.user, id=favorite_id).delete()
    if not deleted:
        return Response({'error': 'Favorite location not found.'}, status=404)
    return Response({'message': 'Favorite location deleted.'})


@api_view(['POST'])
@permission_classes([IsAuthenticated])
@transaction.atomic
def apply_referral_code(request):
    code = str(request.data.get('referral_code', '')).strip().upper()
    if not code:
        return Response({'error': 'referral_code is required.'}, status=400)
    referrer_id = User.objects.filter(referral_code=code).values_list(
        'id',
        flat=True,
    ).first()
    if referrer_id is None:
        return Response({'error': 'Invalid referral code.'}, status=404)
    if referrer_id == request.user.pk:
        return Response({'error': 'Cannot use your own referral code.'}, status=400)

    locked_users = {
        user.pk: user
        for user in User.objects.select_for_update()
        .filter(pk__in=[request.user.pk, referrer_id])
        .order_by('pk')
    }
    new_user = locked_users.get(request.user.pk)
    referrer = locked_users.get(referrer_id)
    if new_user is None or referrer is None or referrer.referral_code != code:
        return Response({'error': 'Invalid referral code.'}, status=404)
    if new_user.referred_by_id:
        return Response({'error': 'A referral code has already been applied.'}, status=400)

    reward = Decimal('10.00')
    new_user.referred_by = referrer
    new_user.referral_bonus_etb = reward
    new_user.wallet_balance_etb += reward
    referrer.referral_bonus_etb += reward
    referrer.wallet_balance_etb += reward
    new_user.save(update_fields=[
        'referred_by',
        'referral_bonus_etb',
        'wallet_balance_etb',
    ])
    referrer.save(update_fields=['referral_bonus_etb', 'wallet_balance_etb'])
    WalletTransaction.objects.bulk_create([
        WalletTransaction(
            user=new_user,
            transaction_type='referral_credit',
            amount_etb=reward,
            description=f'Referral reward for using {code}',
            idempotency_key=f'referral:{new_user.pk}:new-user',
        ),
        WalletTransaction(
            user=referrer,
            transaction_type='referral_credit',
            amount_etb=reward,
            description=f'Referral reward for inviting {new_user.username}',
            idempotency_key=f'referral:{new_user.pk}:referrer',
        ),
    ])
    return Response({
        'message': 'Referral code applied successfully.',
        'bonus_received': 10.0,
        'referred_by': referrer.full_name or referrer.username,
        'wallet_balance_etb': new_user.wallet_balance_etb,
    })


@api_view(['GET'])
@permission_classes([IsAuthenticated])
def referral_status(request):
    if not request.user.referral_code:
        request.user.generate_referral_code()
    return Response({
        'referral_code': request.user.referral_code,
        'referral_bonus_etb': request.user.referral_bonus_etb,
        'wallet_balance_etb': request.user.wallet_balance_etb,
        'referred_count': User.objects.filter(referred_by=request.user).count(),
        'wallet_transactions': [{
            'transaction_type': item.transaction_type,
            'amount_etb': item.amount_etb,
            'description': item.description,
            'created_at': item.created_at,
        } for item in request.user.wallet_transactions.all()[:20]],
    })
