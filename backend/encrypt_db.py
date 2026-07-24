import mysql.connector
import bcrypt
import os
from dotenv import load_dotenv

load_dotenv()

def encrypt_existing_passwords():
    # Connect to the database
    conn = mysql.connector.connect(
        host=os.getenv("DB_HOST", "127.0.0.1"),
        user=os.getenv("DB_USER", "root"),
        password=os.getenv("DB_PASSWORD", ""),
        database=os.getenv("DB_NAME", "kisapmata_db")
    )
    cursor = conn.cursor(dictionary=True)

    # Fetch all doctors
    cursor.execute("SELECT id, security_key FROM doctors")
    doctors = cursor.fetchall()

    for doctor in doctors:
        # Check if the password is already hashed (bcrypt hashes start with $2b$)
        if not doctor['security_key'].startswith('$2b$'):
            # Hash the plaintext password
            hashed_key = bcrypt.hashpw(doctor['security_key'].encode('utf-8'), bcrypt.gensalt())
            
            # Update the row with the new encrypted hash
            cursor.execute(
                "UPDATE doctors SET security_key = %s WHERE id = %s", 
                (hashed_key.decode('utf-8'), doctor['id'])
            )
            print(f"Secured password for Doctor ID {doctor['id']}")

    conn.commit()
    cursor.close()
    conn.close()
    print("Database secured successfully!")

if __name__ == "__main__":
    encrypt_existing_passwords()