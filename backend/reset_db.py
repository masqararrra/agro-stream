"""
Скрипт миграции базы данных.
Использует checkfirst=True — создает только НОВЫЕ таблицы, не трогая существующие данные.
"""
from app.db.session import engine, Base
from app.models.db_models import User, Field, History, Alert, SatelliteLog, IrrigationLog

print("Создаём новые таблицы (существующие данные не затрагиваются)...")
Base.metadata.create_all(bind=engine, checkfirst=True)
print("✅ Миграция успешна.")
print()
print("⚠️  Если нужен полный СБРОС данных, используйте reset_db_HARD.py")
