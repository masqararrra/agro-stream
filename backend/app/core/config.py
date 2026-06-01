import os
from pydantic_settings import BaseSettings
from dotenv import load_dotenv

load_dotenv()

class Settings(BaseSettings):
    PROJECT_NAME: str = "AgroStream Industrial API"
    VERSION: str = "3.1.0"
    API_V1_STR: str = "/api/v1"
    
    GITHUB_TOKEN: str = os.getenv("GITHUB_TOKEN", "")
    DATABASE_URL: str = os.getenv("DATABASE_URL", "sqlite:///./agrostream.db")
    
    # Секреты Sentinel Hub
    SENTINEL_ID: str = os.getenv("SENTINEL_ID", "")
    SENTINEL_SECRET: str = os.getenv("SENTINEL_SECRET", "")
    
    # Безопасность JWT
    SECRET_KEY: str = os.getenv("SECRET_KEY", "agrostream_default_secret_key_change_me_in_prod")
    
    CORS_ORIGINS: list = ["*"]

settings = Settings()
