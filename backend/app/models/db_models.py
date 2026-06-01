from sqlalchemy import Column, Integer, String, Float, DateTime, Boolean, func, ForeignKey
from sqlalchemy.orm import relationship
from sqlalchemy.ext.declarative import declarative_base

Base = declarative_base()

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True, index=True)
    email = Column(String, unique=True, index=True, nullable=False)
    hashed_password = Column(String, nullable=False)
    full_name = Column(String)
    is_active = Column(Boolean, default=True)
    is_admin = Column(Boolean, default=False)
    is_verified = Column(Boolean, default=False)
    verification_code = Column(String, nullable=True)
    
    # Связи
    history = relationship("History", back_populates="owner")
    alerts = relationship("Alert", back_populates="owner")
    satellite_logs = relationship("SatelliteLog", back_populates="owner")
    fields = relationship("Field", back_populates="owner")
    irrigation_logs = relationship("IrrigationLog", back_populates="owner")

class Field(Base):
    __tablename__ = "fields"
    id = Column(Integer, primary_key=True, index=True)
    name = Column(String)
    lat = Column(Float, nullable=False)
    lon = Column(Float, nullable=False)
    crop_type = Column(String)
    owner_id = Column(Integer, ForeignKey("users.id"))
    
    owner = relationship("User", back_populates="fields")

class History(Base):
    __tablename__ = "history"
    id = Column(Integer, primary_key=True, index=True)
    lat = Column(Float, nullable=False)
    lon = Column(Float, nullable=False)
    crop = Column(String, index=True)
    temp = Column(Float)
    humidity = Column(Float)
    precip = Column(Float)
    ndvi = Column(Float, default=0.0) # Индекс вегетации
    recommend = Column(Integer)
    reasoning = Column(String)
    timestamp = Column(DateTime(timezone=True), server_default=func.now())
    owner_id = Column(Integer, ForeignKey("users.id"))
    
    owner = relationship("User", back_populates="history")

class Alert(Base):
    __tablename__ = "alerts"
    id = Column(Integer, primary_key=True, index=True)
    type = Column(String, index=True)
    message = Column(String)
    lat = Column(Float)
    lon = Column(Float)
    is_read = Column(Boolean, default=False)
    timestamp = Column(DateTime(timezone=True), server_default=func.now())
    owner_id = Column(Integer, ForeignKey("users.id"))
    
    owner = relationship("User", back_populates="alerts")

class SatelliteLog(Base):
    __tablename__ = "satellite_logs"
    id = Column(Integer, primary_key=True, index=True)
    lat = Column(Float)
    lon = Column(Float)
    cost_estimate = Column(Float, default=0.01) # Примерная цена запроса
    timestamp = Column(DateTime(timezone=True), server_default=func.now())
    owner_id = Column(Integer, ForeignKey("users.id"))
    
    owner = relationship("User", back_populates="satellite_logs")

class IrrigationLog(Base):
    __tablename__ = "irrigation_logs"
    id = Column(Integer, primary_key=True, index=True)
    date = Column(String, nullable=False)          # Дата: "2026-05-05"
    time_of_day = Column(String, nullable=True)    # Время: "morning", "afternoon", "evening"
    duration_minutes = Column(Integer, nullable=True)  # Длительность полива
    field_name = Column(String, nullable=True)     # Имя поля
    lat = Column(Float, nullable=True)
    lon = Column(Float, nullable=True)
    notes = Column(String, nullable=True)          # Заметки
    timestamp = Column(DateTime(timezone=True), server_default=func.now())
    owner_id = Column(Integer, ForeignKey("users.id"))
    
    owner = relationship("User", back_populates="irrigation_logs")
