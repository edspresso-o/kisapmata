from flask import Flask, request, jsonify
from flask_cors import CORS
import mysql.connector
import os
import time
from datetime import datetime 
from dotenv import load_dotenv
from functools import wraps
import bcrypt
from werkzeug.utils import secure_filename
from flask_limiter import Limiter
from flask_limiter.util import get_remote_address

load_dotenv() 

app = Flask(__name__)
CORS(app)

# --- SECURITY CONFIGURATION ---
# 1. Enforce a 5MB maximum file size limit
app.config['MAX_CONTENT_LENGTH'] = 5 * 1024 * 1024 

# 2. Define the only acceptable file types for ocular scans
ALLOWED_EXTENSIONS = {'png', 'jpg', 'jpeg'}

def allowed_file(filename):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS

# 3. Initialize the rate limiter to prevent brute-force attacks
limiter = Limiter(
    get_remote_address,
    app=app,
    default_limits=["200 per day"]
)

# Grabs the secret key from your .env, or falls back to the hardcoded string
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
@limiter.limit("5 per minute")  # Blocks IPs that spam the login
def login():
    data = request.json
    
    email_raw = data.get('email')
    password_raw = data.get('password') or data.get('security_key')

    if not email_raw or not password_raw:
        return jsonify({"status": "error", "message": "Missing credentials"}), 400

    email = email_raw.strip()
    security_key = password_raw.strip()

    print(f"\n🛠️ [DEBUG] Attempting login -> Email: '{email}'")

    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        
        cursor.execute("SELECT * FROM doctors WHERE email = %s", (email,))
        doctor = cursor.fetchone()

        if doctor and bcrypt.checkpw(security_key.encode('utf-8'), doctor['security_key'].encode('utf-8')):
            doctor_name = doctor["doctor_name"]
            current_time = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
            print(f"🟢 [SECURE ACCESS] {current_time} | USER: {doctor_name} ({email}) logged in successfully.\n")

            cursor.execute("INSERT INTO access_logs (email, doctor_name) VALUES (%s, %s)", (email, doctor_name))
            conn.commit()

            cursor.close()
            conn.close()
            return jsonify({"status": "success", "doctor_name": doctor_name}), 200
        else:
            cursor.close()
            conn.close()
            print(f"🔴 [FAILED ACCESS] Invalid credentials for email: '{email}'\n")
            return jsonify({"status": "error", "message": "Invalid credentials"}), 401
            
    except Exception as e:
        print(f"Database Error: {e}")
        # Patch Information Leakage: Return generic error to user
        return jsonify({"status": "error", "message": "An internal server error occurred."}), 500


# --- ROUTE 2: IMAGE UPLOAD & AI SIMULATION ---
@app.route('/upload_scan', methods=['POST'])
@require_api_key
def upload_scan():
    if 'image' not in request.files:
        return jsonify({"error": "No image provided"}), 400

    file = request.files['image']
    
    # Check if the file is valid and safe
    if file and allowed_file(file.filename):
        # Sanitize the filename to strip out malicious path injections
        safe_filename = secure_filename(file.filename) 
        
        filepath = f"uploads/temp_{int(time.time())}_{safe_filename}"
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
    else:
        return jsonify({"status": "error", "message": "Invalid file type. Only JPG and PNG are allowed."}), 415


# --- ROUTE 3: EXCLUSIVE DATABASE SYNC ROUTE ---
@app.route('/emr_sync', methods=['POST'])
@require_api_key  
def emr_sync():
    data = request.json
    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        
        # Maps the Flutter data to the new MySQL columns
        sql = """INSERT INTO patient_scans 
                 (case_id, anomaly_type, condition_name, probability, urgency, focus_zone, lit_title, notes) 
                 VALUES (%s, %s, %s, %s, %s, %s, %s, %s)"""
        
        val = (
            data.get('case_id', 'Unknown'),
            data.get('anomalyType', 'Unknown'),
            data.get('condition', 'Pending Analysis'),
            data.get('probability', 'N/A'),
            data.get('urgency', 'Unknown'),
            data.get('focusZone', 'N/A'),
            data.get('litTitle', 'N/A'),
            data.get('notes', '')
        )
        
        cursor.execute(sql, val)
        conn.commit()
        
        cursor.close()
        conn.close()
        
        return jsonify({"status": "success", "message": "Record synced securely"}), 200
        
    except Exception as e:
        print(f"Database Sync Error: {e}")
        return jsonify({"status": "error", "message": "Database error"}), 500


# --- ROUTE 4: SECURE DOCTOR REGISTRATION ---
@app.route('/register', methods=['POST'])
@require_api_key  
def register():
    data = request.json
    
    email_raw = data.get('email')
    password_raw = data.get('password') or data.get('security_key')
    doctor_name_raw = data.get('doctor_name')

    if not email_raw or not password_raw or not doctor_name_raw:
        return jsonify({"status": "error", "message": "All fields are required."}), 400

    email = email_raw.strip()
    password = password_raw.strip()
    doctor_name = doctor_name_raw.strip()

    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)

        # 1. Check if the email already exists in the system
        cursor.execute("SELECT id FROM doctors WHERE email = %s", (email,))
        existing_doctor = cursor.fetchone()

        if existing_doctor:
            cursor.close()
            conn.close()
            return jsonify({"status": "error", "message": "A doctor with this email is already registered."}), 409

        # 2. Hash the password before it touches the database
        hashed_password = bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')

        # 3. Save the new doctor profile securely
        cursor.execute(
            "INSERT INTO doctors (email, security_key, doctor_name) VALUES (%s, %s, %s)",
            (email, hashed_password, doctor_name)
        )
        conn.commit()

        cursor.close()
        conn.close()

        print(f"🟢 [NEW USER REGISTERED] Doctor '{doctor_name}' ({email}) added to database.")
        return jsonify({"status": "success", "message": f"Account created for {doctor_name}"}), 201

    except Exception as e:
        print(f"Database Error: {e}")
        # Patch Information Leakage: Return generic error to user
        return jsonify({"status": "error", "message": "An internal server error occurred."}), 500


# --- ROUTE 5: SECURE EMR DATA FETCH ---
@app.route('/get_recent_cases', methods=['GET'])
@require_api_key
def get_recent_cases():
    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True) 
        cursor.execute("SELECT * FROM patient_scans ORDER BY id DESC LIMIT 50")
        cases = cursor.fetchall()
        cursor.close()
        conn.close()
        return jsonify({"status": "success", "data": cases}), 200
    except Exception as e:
        print(f"Database Error: {e}")
        return jsonify({"status": "error", "message": "Failed to fetch clinical records."}), 500


# ==========================================
# THIS MUST ALWAYS BE AT THE VERY BOTTOM
# ==========================================
if __name__ == '__main__':
    if not os.path.exists('uploads'):
        os.makedirs('uploads')
    
    app.run(host='0.0.0.0', port=5000, debug=True)