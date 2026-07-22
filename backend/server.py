# File: server.py
from flask import Flask, request, jsonify
from flask_cors import CORS
import mysql.connector
import os
import time
from datetime import datetime 
from dotenv import load_dotenv
from functools import wraps  # <-- NEW: Required for the security decorator

load_dotenv() 

app = Flask(__name__)
CORS(app)

# --- NEW: SECURITY SETUP ---
# Grabs the secret key from your .env, or falls back to the hardcoded string if not found
API_SECRET_KEY = os.getenv("API_SECRET_KEY", "kisapmata_kdf_2026_secure")

def require_api_key(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        # Look for the Authorization header in the incoming request
        auth_header = request.headers.get('Authorization')
        
        # Check if the header exists AND matches our secret key
        if auth_header and auth_header == f"Bearer {API_SECRET_KEY}":
            return f(*args, **kwargs)
        
        # If it fails, reject the request and log it in the terminal
        print(f"🔴 [SECURITY ALERT] Unauthorized access attempt blocked from {request.remote_addr}")
        return jsonify({"error": "Unauthorized. Invalid or missing API key."}), 401
    return decorated_function


def get_db_connection():
    return mysql.connector.connect(
        host=os.getenv("DB_HOST"),        
        user=os.getenv("DB_USER"),        
        password=os.getenv("DB_PASSWORD"), 
        database=os.getenv("DB_NAME")      
    )

# --- ROUTE 1: CLINICAL LOGIN & SECURE AUDIT LOG ---
@app.route('/login', methods=['POST'])
def login():
    data = request.json
    
    # FIX 1: Grab whatever Flutter sends, whether it's labeled 'password' or 'security_key'
    email_raw = data.get('email')
    password_raw = data.get('password') or data.get('security_key')

    if not email_raw or not password_raw:
        return jsonify({"status": "error", "message": "Missing credentials"}), 400

    # FIX 2: Strip invisible spaces to prevent false rejections
    email = email_raw.strip()
    security_key = password_raw.strip()

    # DEBUG: Print exactly what is being checked in the terminal
    print(f"\n🛠️ [DEBUG] Attempting login -> Email: '{email}' | Pass: '{security_key}'")

    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM doctors WHERE email = %s AND security_key = %s", (email, security_key))
        doctor = cursor.fetchone()

        if doctor:
            doctor_name = doctor["doctor_name"]

            # --- RESTORED: Live Terminal Audit Log ---
            current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            print(f"🟢 [SECURE ACCESS] {current_time} | USER: {doctor_name} ({email}) logged in successfully.\n")

            # --- RESTORED: Permanent Database Audit Log ---
            cursor.execute("INSERT INTO access_logs (email, doctor_name) VALUES (%s, %s)", (email, doctor_name))
            conn.commit()

            cursor.close()
            conn.close()
            return jsonify({"status": "success", "doctor_name": doctor_name}), 200
        else:
            cursor.close()
            conn.close()
            print(f"🔴 [FAILED ACCESS] No database match for email: '{email}'\n")
            return jsonify({"status": "error", "message": "Invalid credentials"}), 401
    except Exception as e:
        print(f"Database Error: {e}")
        return jsonify({"status": "error", "message": str(e)}), 500


# --- ROUTE 2: IMAGE UPLOAD & AI SIMULATION ---
@app.route('/upload_scan', methods=['POST'])
@require_api_key # <-- NEW: The bouncer now protects this route!
def upload_scan():
    if 'image' not in request.files:
        return jsonify({"error": "No image provided"}), 400

    file = request.files['image']
    filepath = f"uploads/temp_{int(time.time())}.jpg"
    file.save(filepath)

    # --- Simulated AI Data ---
    ai_result = {
        "type": "keratitis",
        "condition": "Microbial Keratitis Infiltration",
        "confidence": "91.6%",
        "urgency": "Active Test Target • High Urgency",
        "focus": "Corneal Infiltrate Center",
        "litTitle": "Urgent Keratitis Safety Instructions:",
        "litText": "Microbial Corneal Infections represent high risk. Do not rub the eye. Practice strict hand and face hygiene."
    }

    # Generate a temporary ID
    case_id = f"KDF-TMP-{str(int(time.time()))[-4:]}"

    return jsonify({
        "id": case_id,
        "anomalyType": ai_result["type"],
        "condition": ai_result["condition"],
        "probability": ai_result["confidence"],
        "urgency": ai_result["urgency"],
        "focusZone": ai_result["focus"],
        "litTitle": ai_result["litTitle"],
        "litText": ai_result["litText"]
    })


# --- ROUTE 3: EXCLUSIVE DATABASE SYNC ROUTE ---
@app.route('/emr_sync', methods=['POST'])
# NOTE: I left this route open for now so your Workspace Screen button doesn't break! 
# We will need to update flutter before we can lock this one down.
def emr_sync():
    data = request.json
    
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        sql = """INSERT INTO patient_scans 
                 (case_id, anomaly_type, condition_name, probability, urgency, focus_zone, lit_title, lit_text) 
                 VALUES (%s, %s, %s, %s, %s, %s, %s, %s)"""
        
        values = (
            data.get('case_id'), 
            data.get('anomalyType'), 
            data.get('condition'), 
            data.get('probability'), 
            data.get('urgency'), 
            data.get('focusZone'), 
            data.get('litTitle'), 
            data.get('notes') # Saves doctor notes into the lit_text column
        )
        
        cursor.execute(sql, values)
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({"status": "success", "message": "Data securely logged."}), 200
    except Exception as e:
        print(f"Database Error: {e}")
        return jsonify({"status": "error", "message": str(e)}), 500


if __name__ == '__main__':
    if not os.path.exists('uploads'):
        os.makedirs('uploads')
    app.run(host='0.0.0.0', port=5000, debug=True)