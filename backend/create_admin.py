import sys
import os

# Добавляем путь к приложениею
sys.path.append(os.getcwd())

from app.db.session import SessionLocal, init_db
from app.models.db_models import User
from app.api.auth import get_password_hash

def create_admin():
    init_db()
    db = SessionLocal()
    try:
        admin_email = "admin@agrostream.kz"
        existing_admin = db.query(User).filter(User.email == admin_email).first()
        
        if existing_admin:
            print(f"Админ {admin_email} уже существует.")
            return

        admin_user = User(
            email=admin_email,
            hashed_password=get_password_hash("AgroAdmin2026!"),
            full_name="AgroStream Administrator",
            is_active=True,
            is_admin=True,
            is_verified=True # Админ сразу верифицирован
        )
        db.add(admin_user)
        db.commit()
        print(f"🚀 Аккаунт администратора успешно создан!")
        print(f"Логин: {admin_email}")
        print(f"Пароль: AgroAdmin2026!")
    except Exception as e:
        print(f"Ошибка при создании админа: {e}")
    finally:
        db.close()

if __name__ == "__main__":
    create_admin()
