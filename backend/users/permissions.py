from rest_framework.permissions import BasePermission
from django.utils import timezone

class IsAdminRole(BasePermission):
    """
    Permission check: Allows access only to authenticated Admin users or Staff.
    """
    def has_permission(self, request, view):
        return bool(
            request.user and
            request.user.is_authenticated and
            (getattr(request.user, 'role', None) == 'admin' or request.user.is_staff)
        )


def has_admin_permission(user, permission):
    return bool(
        user
        and user.is_authenticated
        and (
            user.is_superuser
            or (
                getattr(user, 'role', None) == 'admin'
                and user.has_perm(permission)
            )
        )
    )


class _AdminPermission(BasePermission):
    permission = ''
    message = 'You do not have permission to perform this administrative action.'

    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return False
        return has_admin_permission(user, self.permission)


class CanViewReports(_AdminPermission):
    permission = 'trips.view_reports'


class CanViewOperationalData(_AdminPermission):
    permission = 'trips.view_operational_data'


class CanManageDriverFleet(_AdminPermission):
    permission = 'trips.manage_driver_fleet'


class CanManageFinancialSettings(_AdminPermission):
    permission = 'trips.manage_financial_settings'


class CanManageSafetyCases(_AdminPermission):
    permission = 'trips.manage_safety_cases'


class CanViewAuditLog(_AdminPermission):
    permission = 'trips.view_audit_log'


class CanViewRoutingData(_AdminPermission):
    permission = 'trips.view_routing_data'


class CanManageRoutingData(_AdminPermission):
    permission = 'trips.manage_routing_data'


class IsDriverRole(BasePermission):
    """
    Permission check: Allows access only to authenticated Driver users.
    """
    def has_permission(self, request, view):
        return bool(
            request.user and
            request.user.is_authenticated and
            getattr(request.user, 'role', None) == 'driver'
        )


class IsPassengerRole(BasePermission):
    """
    Permission check: Allows access only to authenticated Passenger users.
    """
    def has_permission(self, request, view):
        return bool(
            request.user and
            request.user.is_authenticated and
            getattr(request.user, 'role', None) == 'passenger'
        )


class IsNotTemporarilyBlocked(BasePermission):
    message = 'Account temporarily blocked due to excessive cancellations.'

    def has_permission(self, request, view):
        user = request.user
        if not user or not user.is_authenticated:
            return True
        if not user.is_temporarily_blocked:
            return True
        if user.block_until and user.block_until > timezone.now():
            return False
        user.is_temporarily_blocked = False
        user.block_until = None
        user.save(update_fields=['is_temporarily_blocked', 'block_until'])
        return True


class IsOwnerDriver(BasePermission):
    """
    Permission check: Allows a driver to access only their own profile/documents, or Admin users.
    """
    def has_object_permission(self, request, view, obj):
        if not (request.user and request.user.is_authenticated):
            return False
        if getattr(request.user, 'role', None) == 'admin' or request.user.is_staff:
            return True
        return hasattr(obj, 'user') and obj.user == request.user
