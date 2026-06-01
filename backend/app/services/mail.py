import smtplib
import os
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from app.core.config import settings
import logging

logger = logging.getLogger(__name__)

class MailService:
    @staticmethod
    def send_verification_code(email: str, code: str):
        # Настройки из .env
        smtp_server = os.getenv("SMTP_SERVER", "smtp.gmail.com")
        smtp_port = int(os.getenv("SMTP_PORT", 587))
        smtp_user = os.getenv("SMTP_USER", "")
        smtp_password = os.getenv("SMTP_PASSWORD", "")

        if not smtp_user or not smtp_password:
            logger.warning(f"SMTP не настроен! Код для {email}: {code}")
            return

        msg = MIMEMultipart()
        msg['From'] = smtp_user
        msg['To'] = email
        msg['Subject'] = "Код подтверждения AgroStream"

        body = f"""
        <html>
        <body style="font-family: Arial, sans-serif; background-color: #f4f4f4; padding: 20px;">
            <div style="max-width: 600px; margin: auto; background: white; padding: 40px; border-radius: 15px; box-shadow: 0 4px 10px rgba(0,0,0,0.1);">
                <h2 style="color: #00A36C; text-align: center;">Добро пожаловать в AgroStream!</h2>
                <p style="font-size: 16px; color: #333;">Ваш код для активации интеллектуального мониторинга полей:</p>
                <div style="text-align: center; margin: 30px 0;">
                    <span style="font-size: 32px; font-weight: bold; color: #1B1F24; letter-spacing: 5px; background: #f0f0f0; padding: 10px 20px; border-radius: 10px;">{code}</span>
                </div>
                <p style="font-size: 12px; color: #888;">Если вы не регистрировались в AgroStream, просто проигнорируйте это письмо.</p>
            </div>
        </body>
        </html>
        """
        msg.attach(MIMEText(body, 'html'))

        try:
            with smtplib.SMTP(smtp_server, smtp_port) as server:
                server.starttls()
                server.login(smtp_user, smtp_password)
                server.send_message(msg)
                logger.info(f"Письмо успешно отправлено на {email}")
        except Exception as e:
            logger.error(f"Ошибка отправки почты: {e}")
