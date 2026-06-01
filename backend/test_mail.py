import smtplib
import os
from dotenv import load_dotenv
from email.mime.text import MIMEText

load_dotenv()

def test_smtp():
    server = os.getenv("SMTP_SERVER")
    port = int(os.getenv("SMTP_PORT", 587))
    user = os.getenv("SMTP_USER")
    password = os.getenv("SMTP_PASSWORD")

    print(f"📡 Проверка связи с {server}:{port}...")
    try:
        with smtplib.SMTP(server, port) as smtp:
            smtp.starttls()
            smtp.login(user, password)
            print("✅ Авторизация успешна!")
            
            # Пробуем отправить тестовое письмо самому себе
            msg = MIMEText("Это тестовое письмо от AgroStream. Если вы его видите, значит ваша почта настроена идеально!")
            msg['Subject'] = "AgroStream SMTP Test"
            msg['From'] = user
            msg['To'] = user
            
            smtp.send_message(msg)
            print(f"📧 Тестовое письмо отправлено на {user}")
            return True
    except Exception as e:
        print(f"❌ Ошибка SMTP: {e}")
        return False

if __name__ == "__main__":
    test_smtp()
