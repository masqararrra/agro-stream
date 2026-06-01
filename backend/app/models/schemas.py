from pydantic import BaseModel
from typing import List, Optional
from datetime import datetime

class Coordinates(BaseModel):
    lat: float
    lon: float
    crop_type: Optional[str] = "Пшеница"

class WeatherData(BaseModel):
    temperature: float
    humidity: float
    wind_speed: float
    precipitation_prob_24h: float
    soil_moisture: float 
    evapotranspiration: float

class IrrigationDecision(BaseModel):
    recommend_irrigation: bool
    reasoning: str
    water_saving_liters_per_sqm: float
    ndvi: float = 0.0
    current_weather: WeatherData
    crop_type: str

class AlertSchema(BaseModel):
    id: int
    type: str
    message: str
    lat: float
    lon: float
    is_read: bool
    timestamp: datetime

    class Config:
        from_attributes = True

class HistorySchema(BaseModel):
    id: int
    lat: float
    lon: float
    crop: str
    temp: Optional[float] = None
    humidity: Optional[float] = None
    precip: Optional[float] = None
    recommend: int
    reasoning: str
    timestamp: datetime

    class Config:
        from_attributes = True

class IrrigationLogSchema(BaseModel):
    id: int
    date: str
    time_of_day: Optional[str] = None
    duration_minutes: Optional[int] = None
    field_name: Optional[str] = None
    lat: Optional[float] = None
    lon: Optional[float] = None
    notes: Optional[str] = None
    timestamp: datetime

    class Config:
        from_attributes = True

class IrrigationLogCreate(BaseModel):
    date: str
    time_of_day: Optional[str] = None
    duration_minutes: Optional[int] = None
    field_name: Optional[str] = None
    lat: Optional[float] = None
    lon: Optional[float] = None
    notes: Optional[str] = None

class IrrigationPatternAnalysis(BaseModel):
    total_irrigations: int
    avg_interval_days: Optional[float] = None
    preferred_time: Optional[str] = None
    recommendation: str
