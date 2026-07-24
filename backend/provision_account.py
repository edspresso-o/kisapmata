import mysql.connector
import bcrypt
import os
from dotenv import load_dotenv

load_dotenv()

def provision_new_doctor():
    print("\n=== KISAPMATA IT ADMIN: SECURE ACCOUNT PROVISIONING ===")
    
    # 1. IT Admin inputs the verified details
    doctor_name = input("Enter Doctor's Full Name (e.g., Dr. Jane Doe, OPH): ").strip()
    email = input("Enter Official Hospital Email: ").strip()
    temporary_password = input("Enter a Temporary Secure Password: ").strip()

    if not doctor_name or not email or not temporary_password:
        print("❌ Error: All fields are required.")
        return

    # 2. Hash the password
    hashed_key = bcrypt.hashpw(temporary_password.encode('utf-8'), bcrypt.gensalt())

    try:
        # 3. Connect to the database using the root admin credentials
        conn = mysql.connector.connect(
            host=os.getenv("DB_HOST", "127.0.0.1"),
            user=os.getenv("DB_USER", "root"),
            password=os.getenv("DB_PASSWORD", ""), 
            database=os.getenv("DB_NAME", "kisapmata_db")
        )
        cursor = conn.cursor()

        # 4. Check for duplicates
        cursor.execute("SELECT id FROM doctors WHERE email = %s", (email,))
        if cursor.fetchone():
            print(f"\n❌ ERROR: An account with the email '{email}' already exists.")
            cursor.close()
            conn.close()
            return

        # 5. Insert the new securely hashed profile
        cursor.execute(
            "INSERT INTO doctors (email, security_key, doctor_name) VALUES (%s, %s, %s)", 
            (email, hashed_key.decode('utf-8'), doctor_name)
        )
        
        conn.commit()
        print(f"\n✅ SUCCESS: Account securely provisioned for {doctor_name}.")
        print("Please hand over the temporary credentials to the attending physician securely.")

        cursor.close()
        conn.close()

    except Exception as e:
        print(f"Database Error: {e}")

if __name__ == "__main__":
    provision_new_doctor()