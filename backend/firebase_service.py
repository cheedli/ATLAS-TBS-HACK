import os
import firebase_admin
from firebase_admin import credentials, messaging
from dotenv import load_dotenv

load_dotenv()

cred_path = os.getenv("FIREBASE_CREDENTIALS_PATH", "./firebase-service-account.json")

_initialized = False

def init_firebase():
    global _initialized
    if not _initialized:
        if os.path.exists(cred_path):
            cred = credentials.Certificate(cred_path)
            firebase_admin.initialize_app(cred)
            _initialized = True
            print("Firebase Admin SDK initialized")
        else:
            print(f"WARNING: Firebase credentials not found at {cred_path}")
            print("Push notifications will not work until you add the service account JSON.")


def send_push_notification(token: str, title: str, body: str, data: dict = None):
    if not _initialized:
        print("Firebase not initialized, skipping push notification")
        return None

    message = messaging.Message(
        notification=messaging.Notification(title=title, body=body),
        data=data or {},
        token=token,
    )
    try:
        response = messaging.send(message)
        print(f"FCM sent successfully: {response}")
        return response
    except Exception as e:
        print(f"FCM send error: {e}")
        return None
