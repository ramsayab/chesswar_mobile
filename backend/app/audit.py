from app.models import AuditLog, User


def record_admin_action(
    db,
    actor: User,
    *,
    action: str,
    target_type: str,
    target_id: str | int | None = None,
    details: dict | None = None,
) -> None:
    db.add(
        AuditLog(
            actor_user_id=actor.id,
            action=action,
            target_type=target_type,
            target_id=str(target_id) if target_id is not None else None,
            details=details or {},
        )
    )
