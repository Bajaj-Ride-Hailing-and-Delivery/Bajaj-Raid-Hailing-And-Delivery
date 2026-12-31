from .models import ActivityAuditLog


def record_activity(request, *, action, object_type, object_id='', metadata=None):
    actor = getattr(request, 'user', None)
    if not actor or not actor.is_authenticated:
        return None

    return ActivityAuditLog.objects.create(
        actor=actor,
        actor_role=getattr(actor, 'role', '') or '',
        action=action,
        object_type=object_type,
        object_id=str(object_id or ''),
        metadata=metadata or {},
    )
