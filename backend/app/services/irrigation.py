from app.services.satellite import SentinelHubService
from app.core.config import settings
from app.models.schemas import WeatherData, Coordinates, IrrigationDecision
import requests
import json
import logging

logger = logging.getLogger(__name__)

class IrrigationAgent:
    def analyze(self, weather_data: dict, context: str, coords: Coordinates) -> IrrigationDecision:
        # 1. Получаем реальный NDVI со спутника
        sat_service = SentinelHubService(
            client_id=settings.SENTINEL_ID, 
            client_secret=settings.SENTINEL_SECRET
        )
        real_ndvi = sat_service.get_latest_ndvi(coords.lat, coords.lon)
        ndvi_source = "Свежий спутниковый снимок"
        
        # ЕСЛИ СПУТНИК НЕ ДАЛ ДАННЫХ (ОБЛАКА/ОШИБКА), ИЩЕМ В БАЗЕ ПОСЛЕДНЕЕ ЗНАЧЕНИЕ
        if real_ndvi is None:
            from app.db.session import SessionLocal
            from app.models.db_models import History
            with SessionLocal() as db:
                last_record = db.query(History).filter(
                    History.lat == coords.lat, 
                    History.lon == coords.lon
                ).order_by(History.timestamp.desc()).first()
                if last_record and last_record.ndvi:
                    real_ndvi = last_record.ndvi
                    ndvi_source = "Последнее известное значение (из истории)"
                else:
                    ndvi_source = "Данные со спутника недоступны"

        prompt = {
            "model": "gpt-4o",
            "messages": [
                {
                    "role": "system", 
                    "content": (
                        "Вы — Сверхмощный Интеллект управления орошением. \n"
                        "ВАЖНО: Анализируйте данные спутника Sentinel-2 (NDVI) и погодные тренды.\n"
                        "Если NDVI отсутствует, опирайтесь на влажность почвы и прогнозы.\n"
                        "Ответ строго в JSON: {recommend: bool, reasoning: string, water_saving: number}."
                    )
                },
                {
                    "role": "user", 
                    "content": (
                        f"Культура: {context}. Координаты: {weather_data['location']}. \n"
                        f"ИСТОЧНИК NDVI: {ndvi_source}\n"
                        f"NDVI: {real_ndvi if real_ndvi is not None else 'НЕТ ДАННЫХ'}\n"
                        f"ДАННЫЕ ПОГОДЫ:\n"
                        f"- VPD: {weather_data.get('avg_vpd') or 'НЕТ ДАННЫХ'} kPa\n"
                        f"- Влажность почвы: {f'{weather_data.get('current_soil_moisture') * 100:.1f}%' if weather_data.get('current_soil_moisture') is not None else 'НЕТ ДАННЫХ'}\n"
                        f"- Прогнозы осадков: {list(weather_data['future_precip_models'].values())} мм\n"
                    )
                }
            ],
            "temperature": 0.0
        }
        
        # Подготовка объекта погоды для возврата
        current_weather_info = WeatherData(
            temperature=float(weather_data.get('current_temp') or 0.0),
            humidity=0.0, wind_speed=0.0, 
            precipitation_prob_24h=float(weather_data['future_precip_models'].get('ecmwf') or 0.0), 
            soil_moisture=float(weather_data.get('current_soil_moisture') or 0.0),
            evapotranspiration=float(weather_data.get('past_week_evaporation_total') or 0.0) / 7
        )

        try:
            headers = {
                "Authorization": f"Bearer {settings.GITHUB_TOKEN}", 
                "Content-Type": "application/json"
            }
            resp = requests.post(
                "https://models.inference.ai.azure.com/chat/completions",
                headers=headers,
                json={
                    **prompt,
                    "response_format": {"type": "json_object"}
                },
                timeout=15
            )
            resp.raise_for_status()
            content = resp.json()["choices"][0]["message"]["content"]
            
            try:
                ai_data = json.loads(content)
            except json.JSONDecodeError:
                import re
                match = re.search(r'\{.*\}', content, re.DOTALL)
                if match:
                    ai_data = json.loads(match.group())
                else:
                    raise Exception("Не удалось найти JSON")
            
            return IrrigationDecision(
                recommend_irrigation=bool(ai_data.get("recommend", False)),
                reasoning=f"({ndvi_source}) " + str(ai_data.get("reasoning", "Анализ завершен.")),
                water_saving_liters_per_sqm=float(ai_data.get("water_saving", 0.0)),
                ndvi=float(real_ndvi or 0.0),
                current_weather=current_weather_info,
                crop_type=context.split('.')[0]
            )
        except Exception as e:
            logger.error(f"AI Agent Error: {e}")
            
            # РУЛЕВАЯ МОДЕЛЬ (Fallback) - без заглушек
            soil_moist = weather_data.get('current_soil_moisture')
            temp = weather_data.get('current_temp')
            
            recommend = False
            reasoning = f"Локальный анализ [{ndvi_source}]: "
            
            if temp is None or soil_moist is None:
                reasoning += "Критическая нехватка данных. Рекомендуем ручной осмотр поля."
            elif temp < 0:
                reasoning += f"Заморозки ({temp}°C). Полив невозможен."
            elif real_ndvi is not None and real_ndvi < 0.1:
                reasoning += f"Растительность не обнаружена. Полив не требуется."
            elif soil_moist < 0.35:
                recommend = True
                reasoning += f"Почва сухая ({soil_moist*100:.1f}%). ТРЕБУЕТСЯ ПОЛИВ."
            else:
                reasoning += f"Влажность в норме ({soil_moist*100:.1f}%). Полив не требуется."

            return IrrigationDecision(
                recommend_irrigation=recommend,
                reasoning=reasoning,
                water_saving_liters_per_sqm=0.0,
                ndvi=float(real_ndvi or 0.0),
                current_weather=current_weather_info,
                crop_type=context.split('.')[0]
            )
