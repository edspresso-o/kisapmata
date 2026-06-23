from flask import Flask, request, jsonify
from flask_cors import CORS
import mysql.connector
import os
import time

app = Flask(__name__)
CORS(app)

def get_db_connection():
    return mysql.connector.connect(
        host="localhost",
        user="root",         
        password="", 
        database="kisapmata_db"
    )

# --- 1. NEW: REAL AUTHENTICATION ROUTE ---
@app.route('/login', methods=['POST'])
def login():
    data = request.json
    email = data.get('email')
    security_key = data.get('security_key')

    try:
        conn = get_db_connection()
        cursor = conn.cursor(dictionary=True)
        cursor.execute("SELECT * FROM doctors WHERE email = %s AND security_key = %s", (email, security_key))
        doctor = cursor.fetchone()
        cursor.close()
        conn.close()

        if doctor:
            return jsonify({"status": "success", "doctor_name": doctor["doctor_name"]}), 200
        else:
            return jsonify({"status": "error", "message": "Invalid credentials"}), 401
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500

# --- 2. EXISTING: UPLOAD SCAN ROUTE ---
@app.route('/upload_scan', methods=['POST'])
def upload_scan():
    if 'image' not in request.files:
        return jsonify({"error": "No image provided"}), 400

    file = request.files['image']
    filepath = f"uploads/temp_{int(time.time())}.jpg"
    file.save(filepath)

    # Fake AI result (AI team replaces this later)
    ai_result = {
        "type": "keratitis",
        "condition": "Microbial Keratitis Infiltration",
        "confidence": "91.6%",
        "urgency": "Active Test Target • High Urgency",
        "focus": "Corneal Infiltrate Center",
        "litTitle": "Urgent Keratitis Safety Instructions:",
        "litText": "Microbial Corneal Infections represent high risk. Do not rub the eye. Practice strict hand and face hygiene."
    }

    case_id = f"KDF-{str(int(time.time()))[-5:]}"

    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        sql = """INSERT INTO patient_scans 
                 (case_id, anomaly_type, condition_name, probability, urgency, focus_zone, lit_title, lit_text) 
                 VALUES (%s, %s, %s, %s, %s, %s, %s, %s)"""
        values = (case_id, ai_result["type"], ai_result["condition"], ai_result["confidence"], 
                  ai_result["urgency"], ai_result["focus"], ai_result["litTitle"], ai_result["litText"])
        
        cursor.execute(sql, values)
        conn.commit()
        cursor.close()
        conn.close()
    except Exception as e:
        print(f"Database Error: {e}")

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

# --- 3. NEW: REAL DATA SYNC ROUTE (SAVE NOTES) ---
@app.route('/update_notes', methods=['POST'])
def update_notes():
    data = request.json
    case_id = data.get('case_id')
    notes = data.get('notes')

    try:
        conn = get_db_connection()
        cursor = conn.cursor()
        cursor.execute("UPDATE patient_scans SET lit_text = %s WHERE case_id = %s", (notes, case_id)) # We will store notes in lit_text for this demo if a dedicated notes column wasn't created
        conn.commit()
        cursor.close()
        conn.close()
        return jsonify({"status": "success"}), 200
    except Exception as e:
        return jsonify({"status": "error", "message": str(e)}), 500

if __name__ == '__main__':
    if not os.path.exists('uploads'):
        os.makedirs('uploads')
    app.run(host='0.0.0.0', port=5000, debug=True)