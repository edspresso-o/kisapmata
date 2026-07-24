import mysql.connector
import bcrypt
import os
from dotenv import load_dotenv

load_dotenv()

def reset_doctor_password():
    # 1. Ask the admin for the details
    email = input("Enter the Doctor's Email: ").strip()
    new_password = input("Enter the NEW Password: ").strip()

    if not email or not new_password:
        print("Error: Email and new password cannot be blank.")
        return

    # 2. Hash the new password
    hashed_key = bcrypt.hashpw(new_password.encode('utf-8'), bcrypt.gensalt())

    try:
        # 3. Connect to the database
        conn = mysql.connector.connect(
            host=os.getenv("DB_HOST", "127.0.0.1"),
            user=os.getenv("DB_USER", "root"),
            password=os.getenv("DB_PASSWORD", ""), # Uses your new root password!
            database=os.getenv("DB_NAME", "kisapmata_db")
        )
        cursor = conn.cursor()

        # 4. Overwrite the old hash with the new one
        cursor.execute(
            "UPDATE doctors SET security_key = %s WHERE email = %s", 
            (hashed_key.decode('utf-8'), email)
        )
        
        if cursor.rowcount > 0:
            conn.commit()
            print(f"\n✅ SUCCESS: Password for '{email}' has been reset and securely hashed!")
        else:
            print(f"\n❌ ERROR: No doctor found with the email '{email}'.")

        cursor.close()
        conn.close()

    except Exception as e:
        print(f"Database Error: {e}")

if __name__ == "__main__":
    print("--- Kisapmata Password Reset Utility ---")
    reset_doctor_password()
    