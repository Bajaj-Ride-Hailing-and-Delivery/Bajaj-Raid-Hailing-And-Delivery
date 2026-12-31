from django.conf import settings
from django.db import migrations


GROUP_PERMISSIONS = {
    'Reports Viewer': ('view_reports',),
    'Operations': ('view_operational_data',),
    'Fleet Manager': ('manage_driver_fleet',),
    'Finance Manager': ('manage_financial_settings',),
    'Safety Officer': ('manage_safety_cases',),
    'Auditor': ('view_audit_log',),
    'Routing Viewer': ('view_routing_data',),
    'Routing Manager': ('view_routing_data', 'manage_routing_data'),
    'Full Admin': (
        'view_reports',
        'view_operational_data',
        'manage_driver_fleet',
        'manage_financial_settings',
        'manage_safety_cases',
        'view_audit_log',
        'view_routing_data',
        'manage_routing_data',
    ),
}

PERMISSION_NAMES = {
    'view_reports': 'Can view operational and financial reports',
    'view_operational_data': 'Can view trip and dispatch operations',
    'manage_driver_fleet': 'Can review and manage driver fleet',
    'manage_financial_settings': 'Can manage tariffs, promos, and reward budgets',
    'manage_safety_cases': 'Can manage SOS and cancellation safety cases',
    'view_audit_log': 'Can view activity audit log',
    'view_routing_data': 'Can view road network data',
    'manage_routing_data': 'Can manage road network data',
}


def create_admin_groups(apps, schema_editor):
    Group = apps.get_model('auth', 'Group')
    Permission = apps.get_model('auth', 'Permission')
    ContentType = apps.get_model('contenttypes', 'ContentType')
    User = apps.get_model(*settings.AUTH_USER_MODEL.split('.'))
    database = schema_editor.connection.alias

    content_type, _ = ContentType.objects.using(database).get_or_create(
        app_label='trips',
        model='activityauditlog',
    )
    permissions = {}
    for codename, name in PERMISSION_NAMES.items():
        permission, _ = Permission.objects.using(database).get_or_create(
            content_type_id=content_type.pk,
            codename=codename,
            defaults={'name': name},
        )
        permissions[codename] = permission

    groups = {}
    for name, codenames in GROUP_PERMISSIONS.items():
        group, _ = Group.objects.using(database).get_or_create(name=name)
        group.permissions.add(*(permissions[codename] for codename in codenames))
        groups[name] = group

    admin_group = groups['Full Admin']
    for user in User.objects.using(database).filter(role='admin'):
        user.groups.add(admin_group)


class Migration(migrations.Migration):

    dependencies = [
        ('auth', '0012_alter_user_first_name_max_length'),
        ('contenttypes', '0002_remove_content_type_name'),
        ('trips', '0015_alter_activityauditlog_options'),
        migrations.swappable_dependency(settings.AUTH_USER_MODEL),
    ]

    operations = [
        migrations.RunPython(create_admin_groups, migrations.RunPython.noop),
    ]
