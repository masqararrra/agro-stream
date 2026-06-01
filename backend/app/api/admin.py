from fastapi import APIRouter, Depends
from sqlalchemy.orm import Session
from sqlalchemy import func
from app.db.session import get_db
from app.models.db_models import User, SatelliteLog, Alert
from typing import Dict, Any

from app.api.auth import get_current_user

router = APIRouter()

@router.get("/stats")
def get_admin_stats(
    db: Session = Depends(get_db), 
    current_user: User = Depends(get_current_user)
) -> Dict[str, Any]:
    """
    Статистика для владельца бизнеса (Dashboard). Доступ только для админов.
    """
    if not current_user.is_admin:
        from fastapi import HTTPException
        raise HTTPException(status_code=403, detail="Доступ запрещен: требуется роль администратора")
        
    total_users = db.query(User).count()
    total_sat_requests = db.query(SatelliteLog).count()
    total_cost = db.query(func.sum(SatelliteLog.cost_estimate)).scalar() or 0.0
    
    # Карта угроз: группировка алертов по координатам
    threat_map = db.query(
        Alert.lat, Alert.lon, func.count(Alert.id).label("count")
    ).group_by(Alert.lat, Alert.lon).all()
    
    return {
        "total_users": total_users,
        "satellite_usage": {
            "total_requests": total_sat_requests,
            "estimated_cost_usd": round(total_cost, 2)
        },
        "regional_threats": [
            {"lat": r.lat, "lon": r.lon, "intensity": r.count} for r in threat_map
        ]
    }
