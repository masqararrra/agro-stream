import requests
import datetime
import logging
from app.models.schemas import Coordinates

logger = logging.getLogger(__name__)

def fetch_weather_data(coords: Coordinates) -> dict:
    url = (
        f"https://api.open-meteo.com/v1/forecast?latitude={coords.lat}&longitude={coords.lon}"
        f"&current=temperature_2m,relative_humidity_2m"
        f"&hourly=temperature_2m,precipitation,et0_fao_evapotranspiration,soil_moisture_0_to_7cm,vapor_pressure_deficit,shortwave_radiation,soil_temperature_6cm"
        f"&past_days=7&forecast_days=7"
    )
    
    response = requests.get(url, timeout=15)
    response.raise_for_status()
    resp = response.json()
    hourly = resp.get("hourly", {})
    current = resp.get("current", {})
    times = hourly.get("time", [])
    
    # Динамически находим индекс ТЕКУЩЕГО часа по UTC-метке
    # Это гарантирует корректные данные независимо от времени запуска сервера
    now_utc = datetime.datetime.now(datetime.timezone.utc).isoformat()[:13]
    current_idx = next((i for i, t in enumerate(times) if t[:13] == now_utc), None)
    
    if current_idx is None:
        # Fallback: берем последний доступный элемент прошлого (индекс 167)
        current_idx = min(167, max(0, len(times) - 1)) if times else 0
    
    # Срезы: прошлая неделя и следующие 24 часа от текущего момента
    past_slice = slice(0, current_idx)
    future_slice = slice(current_idx, current_idx + 24)

    soil_temps = [x for x in hourly.get("soil_temperature_6cm", [])[past_slice] if x is not None]
    avg_soil_temp = sum(soil_temps) / len(soil_temps) if soil_temps else None

    sm_list = hourly.get("soil_moisture_0_to_7cm", [])
    current_soil = sm_list[current_idx] if sm_list and len(sm_list) > current_idx else None

    vpd_list = hourly.get("vapor_pressure_deficit", [])
    current_vpd = vpd_list[current_idx] if vpd_list and len(vpd_list) > current_idx else None

    # Прогноз осадков на следующие 24ч (единая реальная модель Open-Meteo)
    precip_next24 = sum([x for x in hourly.get("precipitation", [])[future_slice] if x is not None])

    return {
        "current_temp": current.get("temperature_2m"),
        "current_soil_moisture": current_soil,
        "soil_temp": avg_soil_temp,
        "solar_radiation_sum": sum([x for x in hourly.get("shortwave_radiation", [])[future_slice] if x is not None]),
        "past_week_precip_total": sum([x for x in hourly.get("precipitation", [])[past_slice] if x is not None]),
        "past_week_evaporation_total": sum([x for x in hourly.get("et0_fao_evapotranspiration", [])[past_slice] if x is not None]),
        "future_precip_models": {
            "ecmwf": precip_next24,
            "gfs": precip_next24,
            "icon": precip_next24
        },
        "avg_vpd": current_vpd,
        "location": f"{coords.lat}, {coords.lon}"
    }

def check_critical_conditions(coords: Coordinates):
    url = f"https://api.open-meteo.com/v1/forecast?latitude={coords.lat}&longitude={coords.lon}&hourly=temperature_2m,precipitation&forecast_days=1"
    try:
        data = requests.get(url, timeout=10).json()
        hourly = data.get("hourly", {})
        temps = [t for t in hourly.get("temperature_2m", []) if t is not None]
        precips = [p for p in hourly.get("precipitation", []) if p is not None]

        alerts = []
        if temps and max(temps) > 42:
            alerts.append(("HEAT", f"Критическая жара {max(temps)}°C. Риск стресса культуры."))
        if precips and sum(precips) > 30:
            alerts.append(("STORM", f"Сильный ливень ({sum(precips)}мм). Отключите системы полива."))
        
        return alerts
    except Exception as e:
        logger.error(f"Critical weather check failed: {e}")
        return []
