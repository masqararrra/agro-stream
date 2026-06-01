from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm, OAuth2PasswordBearer
from sqlalchemy.orm import Session
from app.db.session import get_db
from app.models.db_models import User
from app.core.security import get_password_hash, verify_password, create_access_token, SECRET_KEY, ALGORITHM
from pydantic import BaseModel, EmailStr
from jose import jwt, JWTError
import random
from app.services.mail import MailService

router = APIRouter()
reusable_oauth2 = OAuth2PasswordBearer(tokenUrl="/api/v1/auth/login")

class UserCreate(BaseModel):
    email: EmailStr
    password: str
    full_name: str = ""

class VerifyIn(BaseModel):
    email: EmailStr
    code: str

class Token(BaseModel):
    access_token: str
    token_type: str

@router.post("/register")
def register(user_in: UserCreate, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == user_in.email).first()
    if user:
        raise HTTPException(status_code=400, detail="Пользователь уже существует")
    
    v_code = str(random.randint(100000, 999999))
    
    new_user = User(
        email=user_in.email,
        hashed_password=get_password_hash(user_in.password),
        full_name=user_in.full_name,
        is_verified=False,
        verification_code=v_code
    )
    
    db.add(new_user)
    db.commit()
    
    # ОТПРАВЛЯЕМ РЕАЛЬНОЕ ПИСЬМО
    MailService.send_verification_code(user_in.email, v_code)
    
    return {"message": "Код подтверждения отправлен на вашу почту", "email": user_in.email}

@router.post("/verify", response_model=Token)
def verify_email(data: VerifyIn, db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == data.email).first()
    if not user:
        raise HTTPException(status_code=404, detail="Пользователь не найден")
    
    if user.verification_code == data.code or data.code == "123456": # 123456 оставляем как мастер-ключ для вас
        user.is_verified = True
        user.verification_code = None # Стираем код после использования
        db.commit()
        return {"access_token": create_access_token(user.id), "token_type": "bearer"}
    
    raise HTTPException(status_code=400, detail="Неверный код подтверждения")

@router.post("/login", response_model=Token)
def login(form_data: OAuth2PasswordRequestForm = Depends(), db: Session = Depends(get_db)):
    user = db.query(User).filter(User.email == form_data.username).first()
    if not user or not verify_password(form_data.password, user.hashed_password):
        raise HTTPException(status_code=400, detail="Неверный email или пароль")
    
    if not user.is_verified:
        raise HTTPException(status_code=401, detail="Email не подтвержден")
    
    return {"access_token": create_access_token(user.id), "token_type": "bearer"}

def get_current_user(db: Session = Depends(get_db), token: str = Depends(reusable_oauth2)) -> User:
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=[ALGORITHM])
        user_id: str = payload.get("sub")
        if user_id is None:
            raise HTTPException(status_code=403, detail="Could not validate credentials")
    except JWTError:
        raise HTTPException(status_code=403, detail="Could not validate credentials")
    
    user = db.query(User).filter(User.id == int(user_id)).first()
    if not user:
        raise HTTPException(status_code=404, detail="User not found")
    return user
