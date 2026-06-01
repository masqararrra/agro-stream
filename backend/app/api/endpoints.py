from fastapi import APIRouter, HTTPException, BackgroundTasks, Depends
from sqlalchemy.orm import Session
from typing import List, Optional
from app.models.schemas import (
    Coordinates, IrrigationDecision, HistorySchema, AlertSchema,
    IrrigationLogSchema, IrrigationLogCreate, IrrigationPatternAnalysis
)
from app.models.db_models import History, Alert, User, Field, IrrigationLog
from app.services.weather import fetch_weather_data, check_critical_conditions
from app.services.irrigation import IrrigationAgent
from app.db.session import get_db
from app.api.auth import get_current_user
from app.core.config import settings
import requests
import json
import logging
from collections import Counter
from datetime import datetime, timedelta

logger = logging.getLogger(__name__)
router = APIRouter()

@router.get("/crops", response_model=List[str])
def get_crops():
    return ["Пшеница", "Виноград", "Хлопок", "Кукуруза", "Картофель", "Подсолнечник"]

@router.get("/history", response_model=List[HistorySchema])
def get_history(db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    return db.query(History).filter(History.owner_id == current_user.id).order_by(History.timestamp.desc()).limit(15).all()

@router.get("/alerts", response_model=List[AlertSchema])
def get_alerts(db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    return db.query(Alert).filter(Alert.owner_id == current_user.id).order_by(Alert.timestamp.desc()).limit(10).all()

@router.post("/fields")
def save_field(field_in: Coordinates, name: str, db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    new_field = Field(name=name, lat=field_in.lat, lon=field_in.lon, crop_type=field_in.crop_type, owner_id=current_user.id)
    db.add(new_field)
    db.commit()
    return {"status": "Field saved"}

@router.get("/analytics")
def get_analytics(lat: float, lon: float, db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    url = (
        f"https://api.open-meteo.com/v1/forecast?latitude={lat}&longitude={lon}"
        f"&hourly=soil_moisture_0_to_7cm,vapor_pressure_deficit,shortwave_radiation"
        f"&past_days=7&forecast_days=1"
    )
    resp = requests.get(url, timeout=10).json()
    hourly = resp.get("hourly", {})
    
    return {
        "timestamps": hourly.get("time", [])[:168],
        "soil_moisture": hourly.get("soil_moisture_0_to_7cm", [])[:168],
        "vpd": hourly.get("vapor_pressure_deficit", [])[:168],
        "radiation": hourly.get("shortwave_radiation", [])[:168]
    }

@router.get("/fields")
def get_my_fields(db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    return db.query(Field).filter(Field.owner_id == current_user.id).all()

# ─────────────────────────────────────────────────────────────────────────────
# ЖУРНАЛ ПОЛИВА — CRUD
# ─────────────────────────────────────────────────────────────────────────────

@router.get("/irrigation-logs", response_model=List[IrrigationLogSchema])
def get_irrigation_logs(db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    """Возвращает все записи журнала полива текущего пользователя."""
    return db.query(IrrigationLog).filter(
        IrrigationLog.owner_id == current_user.id
    ).order_by(IrrigationLog.date.desc()).all()

@router.post("/irrigation-logs", response_model=IrrigationLogSchema)
def create_irrigation_log(
    log_in: IrrigationLogCreate,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Добавляет запись о поливе на конкретную дату."""
    new_log = IrrigationLog(
        date=log_in.date,
        time_of_day=log_in.time_of_day,
        duration_minutes=log_in.duration_minutes,
        field_name=log_in.field_name,
        lat=log_in.lat,
        lon=log_in.lon,
        notes=log_in.notes,
        owner_id=current_user.id
    )
    db.add(new_log)
    db.commit()
    db.refresh(new_log)
    return new_log

@router.delete("/irrigation-logs/{log_id}")
def delete_irrigation_log(
    log_id: int,
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """Удаляет запись о поливе (снимает галочку)."""
    log = db.query(IrrigationLog).filter(
        IrrigationLog.id == log_id,
        IrrigationLog.owner_id == current_user.id
    ).first()
    if not log:
        raise HTTPException(status_code=404, detail="Запись не найдена")
    db.delete(log)
    db.commit()
    return {"status": "deleted"}

# ─────────────────────────────────────────────────────────────────────────────
# AI АНАЛИЗ ПАТТЕРНОВ ПОЛИВА
# ─────────────────────────────────────────────────────────────────────────────

@router.get("/irrigation-logs/analysis", response_model=IrrigationPatternAnalysis)
def analyze_irrigation_patterns(
    db: Session = Depends(get_db),
    current_user: User = Depends(get_current_user)
):
    """ИИ анализирует паттерны полива: периодичность, предпочтительное время суток и т.д."""
    logs = db.query(IrrigationLog).filter(
        IrrigationLog.owner_id == current_user.id
    ).order_by(IrrigationLog.date.asc()).all()

    if not logs:
        return IrrigationPatternAnalysis(
            total_irrigations=0,
            recommendation="Журнал полива пуст. Начните отмечать дни полива, чтобы ИИ мог составить анализ."
        )

    total = len(logs)
    
    # Средний интервал между поливами
    avg_interval = None
    if total > 1:
        dates = [datetime.strptime(l.date, "%Y-%m-%d") for l in logs]
        intervals = [(dates[i+1] - dates[i]).days for i in range(len(dates)-1)]
        avg_interval = round(sum(intervals) / len(intervals), 1)

    # Предпочтительное время суток
    time_counts = Counter(l.time_of_day for l in logs if l.time_of_day)
    preferred_time = time_counts.most_common(1)[0][0] if time_counts else None
    time_labels = {"morning": "утро", "afternoon": "день", "evening": "вечер"}

    # Формируем промпт для ИИ
    log_summary = "\n".join([
        f"- {l.date}, {l.time_of_day or 'время не указано'}, {l.duration_minutes or '?'} мин, поле: {l.field_name or 'не указано'}"
        for l in logs[-20:]  # Последние 20 записей
    ])

    try:
        prompt = {
            "model": "gpt-4o",
            "messages": [
                {
                    "role": "system",
                    "content": (
                        "Вы — агроном-эксперт. Анализируйте журнал полива фермера.\n"
                        "Найдите паттерны: регулярность, оптимальность времени суток, возможные ошибки.\n"
                        "Дайте конкретную рекомендацию на русском языке. Ответ в JSON: {recommendation: string}"
                    )
                },
                {
                    "role": "user",
                    "content": (
                        f"Журнал полива ({total} записей):\n{log_summary}\n\n"
                        f"Средний интервал: {avg_interval} дней.\n"
                        f"Предпочтительное время: {preferred_time or 'не определено'}."
                    )
                }
            ],
            "response_format": {"type": "json_object"},
            "temperature": 0.3
        }
        resp = requests.post(
            "https://models.inference.ai.azure.com/chat/completions",
            headers={"Authorization": f"Bearer {settings.GITHUB_TOKEN}", "Content-Type": "application/json"},
            json=prompt,
            timeout=15
        )
        resp.raise_for_status()
        ai_data = json.loads(resp.json()["choices"][0]["message"]["content"])
        recommendation = ai_data.get("recommendation", "")
    except Exception as e:
        logger.error(f"AI pattern analysis error: {e}")
        # Локальная аналитика без ИИ
        parts = [f"За период зафиксировано {total} поливов."]
        if avg_interval:
            if avg_interval < 3:
                parts.append("Полив очень частый — возможно переувлажнение.")
            elif avg_interval > 10:
                parts.append("Полив редкий — проверьте уровень влажности почвы.")
            else:
                parts.append(f"Средний интервал {avg_interval} дней — в пределах нормы.")
        if preferred_time:
            label = time_labels.get(preferred_time, preferred_time)
            if preferred_time == "afternoon":
                parts.append("Полив в дневное время приводит к испарению до 30% воды. Рекомендуется утро или вечер.")
            elif preferred_time == "morning":
                parts.append("Утренний полив — оптимальное время. Влага успевает впитаться до жары.")
            elif preferred_time == "evening":
                parts.append("Вечерний полив допустим, но может способствовать развитию грибковых болезней при высокой влажности.")
        recommendation = " ".join(parts)

    return IrrigationPatternAnalysis(
        total_irrigations=total,
        avg_interval_days=avg_interval,
        preferred_time=time_labels.get(preferred_time, preferred_time) if preferred_time else None,
        recommendation=recommendation
    )

# ─────────────────────────────────────────────────────────────────────────────

def background_weather_check(coords: Coordinates, user_id: int):
    from app.db.session import SessionLocal
    db = SessionLocal()
    try:
        alerts_data = check_critical_conditions(coords)
        if alerts_data:
            for a_type, a_msg in alerts_data:
                new_alert = Alert(type=a_type, message=a_msg, lat=coords.lat, lon=coords.lon, owner_id=user_id)
                db.add(new_alert)
            db.commit()
    finally:
        db.close()

@router.post("/analyze", response_model=IrrigationDecision)
def analyze_field(coords: Coordinates, background_tasks: BackgroundTasks, db: Session = Depends(get_db), current_user: User = Depends(get_current_user)):
    background_tasks.add_task(background_weather_check, coords, current_user.id)
    
    try:
        weather_context = fetch_weather_data(coords)
        ctx = f"{coords.crop_type}. Индустриальный анализ."
        decision = IrrigationAgent().analyze(weather_context, ctx, coords)
        from app.models.db_models import SatelliteLog
        
        sat_log = SatelliteLog(lat=coords.lat, lon=coords.lon, owner_id=current_user.id, cost_estimate=0.02)
        db.add(sat_log)

        new_history = History(
            lat=coords.lat, lon=coords.lon, crop=coords.crop_type,
            temp=weather_context.get('current_temp'),
            humidity=0.0,
            precip=weather_context.get('future_precip_models', {}).get('ecmwf'),
            recommend=int(decision.recommend_irrigation),
            reasoning=decision.reasoning,
            owner_id=current_user.id
        )
        db.add(new_history)
        db.commit()
        db.refresh(new_history)
            
        return decision
    except Exception as e:
        db.rollback()
        logger.error(f"ERROR IN /analyze: {str(e)}", exc_info=True)
        raise HTTPException(status_code=500, detail=str(e))
