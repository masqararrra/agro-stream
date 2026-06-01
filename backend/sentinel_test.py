import requests
import sys

CLIENT_ID = "bc39f9b1-8434-45a3-b742-e40fee5f4b57"
CLIENT_SECRET = "US1Hn6GpwH99Hv1lA0GNXNhwgptdFiRk" 

def test_sentinel():
    print(f"--- Тестирование Sentinel Hub ---")
    print(f"Используемый ID: {CLIENT_ID}")
    
    auth_url = "https://services.sentinel-hub.com/auth/realms/main/protocol/openid-connect/token"
    data = {
        "grant_type": "client_credentials",
        "client_id": CLIENT_ID,
        "client_secret": CLIENT_SECRET
    }
    
    try:
        response = requests.post(auth_url, data=data)
        if response.status_code == 200:
            print("✅ УСПЕХ: Токен получен!")
            token = response.json().get("access_token")
            print(f"Token (первые 20 символов): {token[:20]}...")
            return True
        else:
            print(f"❌ ОШИБКА АВТОРИЗАЦИИ: {response.status_code}")
            print(f"Ответ сервера: {response.text}")
            return False
    except Exception as e:
        print(f"❌ КРИТИЧЕСКАЯ ОШИБКА: {str(e)}")
        return False

if __name__ == "__main__":
    test_sentinel()
