import logging
from apscheduler.schedulers.background import BackgroundScheduler
from app.db.session import SessionLocal
from app.models.db_models import Field, Alert
from app.services.weather import check_critical_conditions
from app.models.schemas import Coordinates

logger = logging.getLogger(__name__)

def monitor_all_fields():
    """
    Фоновая задача: обход всех полей и проверка на критические угрозы.
    """
    db = SessionLocal()
    try:
        fields = db.query(Field).all()
        logger.info(f"Background monitoring: checking {len(fields)} fields")
        
        for field in fields:
            coords = Coordinates(lat=field.lat, lon=field.lon, crop_type=field.crop_type)
            # Проверяем на экстремальную погоду
            alerts = check_critical_conditions(coords)
            
            if alerts:
                for a_type, a_msg in alerts:
                    # Проверяем, не создавали ли мы такой алерт недавно (чтобы не спамить)
                    new_alert = Alert(
                        type=a_type,
                        message=f"[{field.name}] {a_msg}",
                        lat=field.lat,
                        lon=field.lon,
                        owner_id=field.owner_id
                    )
                    db.add(new_alert)
                db.commit()
                logger.warning(f"ALERT generated for field {field.name}")
                
    except Exception as e:
        logger.error(f"Monitoring error: {e}")
    finally:
        db.close()

def start_monitoring():
    scheduler = BackgroundScheduler()
    # Запускаем проверку каждые 60 минут
    scheduler.add_job(monitor_all_fields, 'interval', minutes=60)
    scheduler.start()
    logger.info("Background monitoring service STARTED")
