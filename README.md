# 🌾 AgroStream — Умное орошение для агропромышленности

AgroStream — это система интеллектуального управления орошением сельскохозяйственных полей на основе спутниковых данных Sentinel Hub, погодных условий и аналитики.

## 📁 Архитектура проекта

Проект состоит из двух основных компонентов:

### 1. Backend (`backend/`)
FastAPI-based REST API для управления данными об орошении.

**Технологии:**
- **FastAPI** — высокопроизводительный веб-фреймворк
- **PostgreSQL / SQLite** — база данных
- **SQLAlchemy** — ORM для работы с БД
- **Docker** — контейнеризация
- **Sentinel Hub** — интеграция со спутниковыми данными
- **JWT** — аутентификация
- **APScheduler** — фоновые задачи мониторинга

**Основные сервисы:**
- `services/satellite.py` — получение спутниковых данных Sentinel
- `services/weather.py` — прогноз погоды
- `services/irrigation.py` — расчёт норм полива
- `services/monitor.py` — фоновый мониторинг полей
- `services/mail.py` — отправка уведомлений

### 2. Mobile App (`agrostream_mobile/`)
Flutter-приложение для просмотра карт полей и аналитики.

**Технологии:**
- **Flutter** — кроссплатформенная разработка
- **flutter_map** — отображение карт (OpenStreetMap)
- **Riverpod** — управление состоянием
- **fl_chart** — графики и аналитика
- **Dio** — HTTP-клиент с кэшированием

**Экраны:**
- `auth/` — авторизация и регистрация
- `map/` — карта полей с анализом
- `analytics/` — аналитические отчёты

## 🚀 Быстрый старт

### Предварительные требования

- Python 3.11+
- Flutter SDK (для мобильного приложения)
- Docker (опционально, для PostgreSQL)

### Backend

```bash
cd backend

# Установка зависимостей
pip install -r requirements.txt

# Запуск
uvicorn app.main:app --reload --port 8000
```

API будет доступен по адресу: http://localhost:8000
Документация (Swagger): http://localhost:8000/docs

### Docker

```bash
cd backend
docker-compose up -d
```

### Mobile App

```bash
cd agrostream_mobile
flutter pub get
flutter run
```

## ⚙️ Конфигурация

Скопируйте `.env.example` в `.env` и заполните переменные:

```bash
cp .env.example .env
```

**Переменные окружения:**

| Переменная | Описание |
|---|---|
| `DATABASE_URL` | URL подключения к БД |
| `SENTINEL_ID` | Client ID для Sentinel Hub |
| `SENTINEL_SECRET` | Client Secret для Sentinel Hub |
| `SECRET_KEY` | Секретный ключ для JWT |
| `GITHUB_TOKEN` | Токен GitHub (опционально) |

## 🔐 API Endpoints

| Метод | Путь | Описание |
|---|---|---|
| POST | `/api/v1/auth/login` | Вход в систему |
| POST | `/api/v1/auth/register` | Регистрация |
| GET | `/api/v1/fields` | Список полей |
| GET | `/api/v1/fields/{id}` | Детали поля |
| GET | `/api/v1/irrigation/recommendations` | Рекомендации по поливу |
| GET | `/api/v1/weather/forecast` | Прогноз погоды |
| GET | `/api/v1/satellite/ndvi` | Индекс NDVI со спутника |
| GET | `/api/v1/admin/users` | Управление пользователями |

## 📄 Лицензия

MIT
