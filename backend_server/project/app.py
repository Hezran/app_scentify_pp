import os
from functools import wraps
from flask import Flask, request, jsonify, render_template, redirect, url_for, session, flash, send_from_directory
from flask_cors import CORS
import firebase_admin
from firebase_admin import credentials, auth
import requests
import pymysql
from sklearn.metrics.pairwise import cosine_similarity
from sklearn.feature_extraction.text import CountVectorizer
from flask import Flask, request, jsonify
import numpy as np
import json
from datetime import datetime, timedelta


# Setup
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
TEMPLATE_DIR = os.path.join(BASE_DIR, "templates")
STATIC_DIR = os.path.join(BASE_DIR, "static")

app = Flask(__name__, template_folder=TEMPLATE_DIR, static_folder=STATIC_DIR)
app.secret_key = "supersecretkey"
CORS(app)

# Firebase Admin Init
cred = credentials.Certificate("project/firebase_admin.json")
firebase_admin.initialize_app(cred)
FIREBASE_API_KEY = "AIzaSyD13Nl_5O0_7b-3SaXF4y9bu8pvKiMNP9M"

# Koneksi DB (ganti sesuai konfigurasi kamu)
def get_db_connection():
    return pymysql.connect(
        host="localhost",
        user="root",
        password="",  # ganti jika ada password
        db="parfum_app1",  # ganti dengan nama DB kamu
        cursorclass=pymysql.cursors.DictCursor
    )

# Middleware untuk login check
def login_required(f):
    @wraps(f)
    def decorated_function(*args, **kwargs):
        if "user" not in session:
            return redirect(url_for("login"))
        return f(*args, **kwargs)
    return decorated_function

# Homepage
@app.route("/")
@login_required
def homepage():
    return render_template("home.html", username=session["username"])

# LOGIN BACKEND
@app.route("/login", methods=["GET", "POST"])
def login():
    success_message = None
    if session.get('register_success'):
        success_message = 'Akun berhasil didaftarkan! Silakan login.'
        session.pop('register_success', None)

    if request.method == "GET":
        return render_template("login.html", success_message=success_message)

    data = request.form
    email = data.get("email")
    password = data.get("password")

    try:
        url = f"https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key={FIREBASE_API_KEY}"
        payload = {
            "email": email,
            "password": password,
            "returnSecureToken": True
        }
        response = requests.post(url, json=payload)
        result = response.json()

        if "idToken" in result:
            # Verifikasi token dan ambil custom claims
            # decoded_token = firebase_admin.auth.verify_id_token(result["idToken"])
            # custom_claims = decoded_token.get("source")

            # # Periksa apakah pengguna berasal dari "web"
            # if custom_claims != "web":
            #     return render_template("login.html", error="Akses ditolak. Akun ini tidak diizinkan login di admin.")

            session["username"] = result.get("displayName") or email.split("@")[0]
            session["user"] = {
                "email": email,
                "uid": result.get("localId")
            }
            return redirect(url_for("homepage"))
        else:
            error_message = result.get("error", {}).get("message", "Login gagal")
            return render_template("login.html", error=error_message)

    except Exception as e:
        return render_template("login.html", error=str(e))
    
# LOGOUT
@app.route("/logout")
def logout():
    session.clear()
    return redirect(url_for("login"))

# REGISTER
@app.route("/register", methods=["GET", "POST"])
def register():
    if request.method == "POST":
        data = request.form
        username = data.get("username")
        email = data.get("email")
        password = data.get("password")
        confirm_password = data.get("confirm_password")

        # Validasi input kosong
        if not all([username, email, password, confirm_password]):
            return render_template("register.html", error="Semua field wajib diisi")

        # Validasi password match
        if password != confirm_password:
            return render_template("register.html", error="Password dan konfirmasi tidak cocok")

        # Validasi panjang password
        if len(password) < 6:
            return render_template("register.html", error="Password minimal 6 karakter")

        try:
            # Cek apakah email sudah terdaftar di Firebase
            try:
                auth.get_user_by_email(email)
                # Jika user ditemukan, email sudah terdaftar
                return render_template("register.html", error="Email sudah terdaftar. Silakan gunakan email lain atau login.")
            except auth.UserNotFoundError:
                # Email belum terdaftar, lanjutkan pembuatan user
                pass

            # Daftarkan user ke Firebase Authentication
            user = auth.create_user(
                email=email,
                password=password,
                display_name=username
            )

            # Set success message untuk ditampilkan di login page
            session['register_success'] = True
            
            return redirect(url_for("login"))

        except Exception as e:
            error_message = str(e)
            
            # Handle error messages dengan lebih user-friendly
            if "EMAIL_EXISTS" in error_message or "already exists" in error_message:
                error_message = "Email sudah terdaftar. Silakan gunakan email lain atau login."
            elif "WEAK_PASSWORD" in error_message:
                error_message = "Password terlalu lemah. Gunakan kombinasi huruf, angka, dan simbol."
            elif "INVALID_EMAIL" in error_message:
                error_message = "Format email tidak valid."
            
            return render_template("register.html", error=error_message)

    return render_template("register.html")  # Untuk metode GET

# PROFILE
@app.route("/profile")
@login_required
def profile():
    return render_template("profile.html",
                           username=session.get("username"),
                           email=session["user"].get("email"))

# EDIT PROFILE
@app.route("/edit_profile", methods=["GET", "POST"])
@login_required
def edit_profile():
    if request.method == "GET":
        return render_template("edit_profile.html", username=session.get("username"))

    new_username = request.form.get("username")
    uid = session["user"]["uid"]

    try:
        auth.update_user(uid, display_name=new_username)
        session["username"] = new_username
        return redirect(url_for("profile"))
    except Exception as e:
        return render_template("edit_profile.html", username=session.get("username"), error=str(e))

@app.route("/kelola_parfum")
@login_required
def kelola_parfum():
    sort_order = request.args.get("sort", "newest")  # Default ke terbaru
    filter_time = request.args.get("filter", "all")
    
    conn = get_db_connection()
    with conn.cursor() as cursor:
        # Base query
        base_query = "SELECT * FROM parfum"
        where_clauses = []
        
        # Filter berdasarkan waktu
        now = datetime.now()
        if filter_time == "today":
            today_start = now.replace(hour=0, minute=0, second=0, microsecond=0)
            where_clauses.append(f"created_at >= '{today_start.strftime('%Y-%m-%d %H:%M:%S')}'")
        elif filter_time == "week":
            week_start = now - timedelta(days=7)
            where_clauses.append(f"created_at >= '{week_start.strftime('%Y-%m-%d %H:%M:%S')}'")
        elif filter_time == "month":
            month_start = now - timedelta(days=30)
            where_clauses.append(f"created_at >= '{month_start.strftime('%Y-%m-%d %H:%M:%S')}'")
        
        # Build query with WHERE clause if needed
        if where_clauses:
            base_query += " WHERE " + " AND ".join(where_clauses)
        
        # Sort order
        if sort_order == "desc":
            base_query += " ORDER BY harga DESC"
        elif sort_order == "asc":
            base_query += " ORDER BY harga ASC"
        elif sort_order == "newest":
            base_query += " ORDER BY created_at DESC, id_parfum DESC"
        elif sort_order == "oldest":
            base_query += " ORDER BY created_at ASC, id_parfum ASC"
        else:
            base_query += " ORDER BY created_at DESC, id_parfum DESC"
        
        cursor.execute(base_query)
        data = cursor.fetchall()

    # Parse marketplace_links dan offline_store, dan cek apakah item baru
    today = datetime.now().date()
    for parfum in data:
        parfum['marketplace_links_parsed'] = parse_json_links(parfum.get('marketplace_links'))
        parfum['offline_store_parsed'] = parse_json_links(parfum.get('offline_store'))
        
        # Tandai sebagai "baru" jika ditambahkan dalam 24 jam terakhir
        if parfum.get('created_at'):
            if isinstance(parfum['created_at'], datetime):
                time_diff = datetime.now() - parfum['created_at']
                parfum['is_new'] = time_diff.total_seconds() < 86400  # 24 jam
            else:
                parfum['is_new'] = False
        else:
            parfum['is_new'] = False

    conn.close()
    username = session.get("username")
    return render_template(
        "kelola_parfum.html", 
        parfums=data, 
        username=username, 
        sort_order=sort_order,
        current_filter=filter_time,
        total_parfums=len(data)
    )


def parse_json_links(raw_data):
    """
    Parse JSON array string menjadi Python list
    """
    if not raw_data or str(raw_data).strip() == '' or raw_data == 'None' or raw_data == 'null':
        return []
    
    raw_data = str(raw_data).strip()
    
    # Jika kosong atau hanya brackets
    if raw_data in ['[]', '[""]', "['']", '']:
        return []
    
    # Coba parse sebagai JSON (mungkin perlu multiple attempts untuk double-encoded)
    parsed = raw_data
    parse_attempts = 0
    max_attempts = 3
    
    while isinstance(parsed, str) and parse_attempts < max_attempts:
        if not parsed.startswith('[') and not parsed.startswith('"'):
            # Bukan JSON, mungkin single value atau comma-separated
            break
            
        try:
            new_parsed = json.loads(parsed)
            parsed = new_parsed
            parse_attempts += 1
        except json.JSONDecodeError:
            break
    
    # Handle hasil parsing
    if isinstance(parsed, list):
        # Bersihkan setiap item
        cleaned_items = []
        for item in parsed:
            if item is not None:
                clean_item = str(item).strip()
                # Hapus kutip berlebih
                while (clean_item.startswith('"') and clean_item.endswith('"')) or \
                      (clean_item.startswith("'") and clean_item.endswith("'")):
                    clean_item = clean_item[1:-1].strip()
                clean_item = clean_item.strip('"\'').strip()
                if clean_item and clean_item not in ['null', 'None', '']:
                    cleaned_items.append(clean_item)
        return cleaned_items
    
    elif isinstance(parsed, str):
        # Mungkin format lama comma-separated
        if ',' in parsed:
            items = parsed.split(',')
            return [item.strip().strip('"\'').strip() for item in items if item.strip()]
        else:
            clean_item = parsed.strip().strip('"\'').strip()
            return [clean_item] if clean_item else []
    
    return []

@app.route("/api/parfum", methods=["GET"])
def api_get_parfum():
    conn = get_db_connection()
    with conn.cursor() as cursor:
        cursor.execute("SELECT * FROM parfum ORDER BY id_parfum ASC")
        parfums = cursor.fetchall()
    conn.close()
    for p in parfums:
        try:
            p["marketplace_links"] = json.loads(p["marketplace_links"]) if p["marketplace_links"] else []
        except Exception:
            p["marketplace_links"] = []
        try:
            p["offline_store"] = json.loads(p["offline_store"]) if p["offline_store"] else []
        except Exception:
            p["offline_store"] = []
    return jsonify(parfums)


@app.route("/tambah_parfum", methods=["POST"])
@login_required
def tambah_parfum():
    data = request.form
    
    # Ambil semua data dari form
    merk_parfum = data.get("merk_parfum")
    nama_parfum = data.get("nama_parfum")
    konsentrasi = data.get("konsentrasi")
    ukuran = data.get("ukuran")
    harga = data.get("harga")
    gender = data.get("gender")
    range_umur = data.get("range_umur")
    ketahanan = data.get("ketahanan")
    occasion = data.get("occasion")
    image_url = data.get("image_url")
    aroma = data.get("aroma")
    description = data.get("description")
    
    # Ambil dan normalize marketplace_links dan offline_store
    marketplace_links_raw = data.get("marketplace_links", "[]")
    offline_store_raw = data.get("offline_store", "[]")
    
    # Normalize ke format JSON yang benar
    marketplace_links = normalize_links(marketplace_links_raw)
    offline_store = normalize_links(offline_store_raw)
    
    print(f"Received marketplace_links: {marketplace_links_raw}")
    print(f"Normalized marketplace_links: {marketplace_links}")
    print(f"Received offline_store: {offline_store_raw}")
    print(f"Normalized offline_store: {offline_store}")

    # Tangani website - gunakan string kosong bukan None
    website = data.get("website", "").strip() or ""

    conn = get_db_connection()
    with conn.cursor() as cursor:
        cursor.execute("""
            INSERT INTO parfum (merk_parfum, nama_parfum, konsentrasi, ukuran, harga, 
                               gender, range_umur, ketahanan, occasion, image_url, 
                               aroma, website, description, marketplace_links, 
                               offline_store, created_at)
            VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, NOW())
        """, (merk_parfum, nama_parfum, konsentrasi, ukuran, harga, 
              gender, range_umur, ketahanan, occasion, image_url, 
              aroma, website, description, marketplace_links, offline_store))
        conn.commit()
    conn.close()
    
    flash("Parfum berhasil ditambahkan!", "success")
    return redirect(url_for('kelola_parfum'))

def normalize_links(raw_data):
    """
    Normalize berbagai format data links menjadi valid JSON array
    """
    if not raw_data or str(raw_data).strip() == '' or raw_data == 'None' or raw_data == 'null':
        return "[]"
    
    raw_data = str(raw_data).strip()
    
    # Coba parse sebagai JSON dulu
    try:
        parsed = json.loads(raw_data)
        if isinstance(parsed, list):
            # Bersihkan setiap item dari kutip ekstra
            cleaned_items = []
            for item in parsed:
                if item:
                    clean_item = str(item).strip()
                    # Hapus kutip di awal dan akhir
                    clean_item = clean_item.strip('"\'')
                    if clean_item:
                        cleaned_items.append(clean_item)
            return json.dumps(cleaned_items)
        elif isinstance(parsed, str):
            # Jika hasil parse adalah string, bersihkan dan jadikan array
            clean_item = parsed.strip().strip('"\'')
            return json.dumps([clean_item]) if clean_item else "[]"
        return "[]"
    except json.JSONDecodeError:
        pass
    
    # Jika format lama dengan [ tapi tidak valid JSON
    if raw_data.startswith('['):
        try:
            # Remove [ dan ]
            content = raw_data[1:]
            if content.endswith(']'):
                content = content[:-1]
            
            if not content.strip():
                return "[]"
            
            # Split by comma dan clean
            items = []
            current_item = ''
            in_quotes = False
            
            for char in content:
                if char == '"' or char == "'":
                    in_quotes = not in_quotes
                elif char == ',' and not in_quotes:
                    item = current_item.strip().strip('"\'').strip()
                    if item:
                        items.append(item)
                    current_item = ''
                else:
                    current_item += char
            
            # Jangan lupa item terakhir
            if current_item.strip():
                item = current_item.strip().strip('"\'').strip()
                if item:
                    items.append(item)
            
            return json.dumps(items) if items else "[]"
        except Exception as e:
            print(f"Error parsing array format: {e}")
            pass
    
    # Treat sebagai single item, bersihkan kutip
    clean_item = raw_data.strip().strip('"\'').strip()
    if clean_item:
        return json.dumps([clean_item])
    
    return "[]"

@app.route("/edit_parfum/<int:id>", methods=["GET", "POST"])
@login_required
def edit_parfum(id):
    conn = get_db_connection()
    with conn.cursor() as cursor:
        if request.method == "POST":
            data = request.form
            
            # DEBUG: Print semua data yang diterima
            print("=" * 50)
            print("RECEIVED FORM DATA:")
            for key, value in data.items():
                print(f"  {key}: {value}")
            print("=" * 50)
            
            # Ambil dan normalize JSON dari hidden input
            marketplace_links_raw = data.get("marketplace_links", "[]")
            offline_store_raw = data.get("offline_store", "[]")
            
            print(f"RAW marketplace_links: '{marketplace_links_raw}'")
            print(f"RAW offline_store: '{offline_store_raw}'")
            
            # Normalize ke format JSON yang benar
            marketplace_links = normalize_links(marketplace_links_raw)
            offline_store = normalize_links(offline_store_raw)
            
            print(f"NORMALIZED marketplace_links: '{marketplace_links}'")
            print(f"NORMALIZED offline_store: '{offline_store}'")
            
            # Tangani website - gunakan string kosong bukan None
            website = data.get("website", "").strip() or ""
            
            sql = """
                UPDATE parfum SET 
                    merk_parfum=%s, nama_parfum=%s, konsentrasi=%s, ukuran=%s,
                    harga=%s, aroma=%s, gender=%s, range_umur=%s, ketahanan=%s, 
                    occasion=%s, image_url=%s, description=%s, website=%s, 
                    marketplace_links=%s, offline_store=%s
                WHERE id_parfum=%s
            """
            
            params = (
                data.get("merk_parfum"),
                data.get("nama_parfum"),
                data.get("konsentrasi"),
                data.get("ukuran"),
                data.get("harga"),
                data.get("aroma"),
                data.get("gender"),
                data.get("range_umur"),
                data.get("ketahanan"),
                data.get("occasion"),
                data.get("image_url"),
                data.get("description"),
                website,
                marketplace_links,
                offline_store,
                id
            )
            
            print(f"SQL PARAMS marketplace_links: '{params[13]}'")
            print(f"SQL PARAMS offline_store: '{params[14]}'")
            
            try:
                cursor.execute(sql, params)
                conn.commit()
                
                # Verify data tersimpan
                cursor.execute("SELECT marketplace_links, offline_store FROM parfum WHERE id_parfum=%s", (id,))
                saved = cursor.fetchone()
                print(f"SAVED IN DB marketplace_links: '{saved['marketplace_links']}'")
                print(f"SAVED IN DB offline_store: '{saved['offline_store']}'")
                print("=" * 50)
                
                flash(f'Parfum berhasil diperbarui!', 'success')
            except Exception as e:
                conn.rollback()
                flash(f'Error: {str(e)}', 'error')
                print(f"Database error: {e}")
            
            conn.close()
            return redirect(url_for("kelola_parfum"))

        # GET request
        cursor.execute("SELECT * FROM parfum WHERE id_parfum=%s", (id,))
        parfum = cursor.fetchone()
        
        if not parfum:
            conn.close()
            flash('Parfum tidak ditemukan!', 'error')
            return redirect(url_for("kelola_parfum"))
        
        # DEBUG: Print data dari database
        print("=" * 50)
        print("LOADING FROM DB:")
        print(f"  marketplace_links: '{parfum.get('marketplace_links')}'")
        print(f"  offline_store: '{parfum.get('offline_store')}'")
        
        # Normalize data lama ke JSON yang valid
        parfum['marketplace_links'] = normalize_links(parfum.get('marketplace_links'))
        parfum['offline_store'] = normalize_links(parfum.get('offline_store'))
        
        print(f"NORMALIZED for template:")
        print(f"  marketplace_links: '{parfum['marketplace_links']}'")
        print(f"  offline_store: '{parfum['offline_store']}'")
        print("=" * 50)
        
        conn.close()
    
    return render_template("edit_parfum.html", parfum=parfum)


# HAPUS DATA PARFUM
@app.route("/hapus_parfum/<int:id>")
@login_required
def hapus_parfum(id):
    conn = get_db_connection()
    try:
        with conn.cursor() as cursor:
            # 1. Hapus dulu data terkait di tabel parfum_aroma (child)
            cursor.execute("DELETE FROM parfum_aroma WHERE id_parfum=%s", (id,))
            
            # 2. Baru hapus data parfum (parent)
            cursor.execute("DELETE FROM parfum WHERE id_parfum=%s", (id,))
            
            conn.commit()
            flash('Parfum berhasil dihapus!', 'success')
    except Exception as e:
        conn.rollback()
        flash(f'Gagal menghapus parfum: {str(e)}', 'error')
    finally:
        conn.close()
    return redirect(url_for("kelola_parfum"))

# FORMAT RUPIAH BIAR ENAK DATA NYA
def format_rupiah(value):
    try:
        return "Rp {:,.2f}".format(value).replace(',', 'X').replace('.', ',').replace('X', '.')
    except:
        return value

app.jinja_env.filters['rupiah'] = format_rupiah

@app.route("/cari_parfum", methods=["GET"])
def cari_parfum():
    keyword = request.args.get("keyword", "")
    conn = get_db_connection()
    with conn.cursor() as cursor:
        # Cari di nama_parfum, merk_parfum, dan aroma (join parfum_aroma dan aroma)
        sql = """
            SELECT p.*, GROUP_CONCAT(a.nama_aroma SEPARATOR ', ') as all_aroma
            FROM parfum p
            LEFT JOIN parfum_aroma pa ON p.id_parfum = pa.id_parfum
            LEFT JOIN aroma a ON pa.aroma_id = a.aroma_id
            WHERE p.nama_parfum LIKE %s OR p.merk_parfum LIKE %s OR a.nama_aroma LIKE %s
            GROUP BY p.id_parfum
        """
        like_keyword = f"%{keyword}%"
        cursor.execute(sql, (like_keyword, like_keyword, like_keyword))
        results = cursor.fetchall()
    conn.close()
    return jsonify(results)

@app.route("/api/parfum/brand/<brand_name>", methods=["GET"])
def api_get_parfum_by_brand(brand_name):
    conn = get_db_connection()
    with conn.cursor() as cursor:
        cursor.execute(
            "SELECT * FROM parfum WHERE merk_parfum LIKE %s ORDER BY id_parfum ASC",
            (f"%{brand_name}%",)
        )
        parfums = cursor.fetchall()
    conn.close()
    return jsonify(parfums)

@app.route("/api/parfum/aroma/<aroma_name>", methods=["GET"])
def api_get_parfum_by_aroma(aroma_name):
    conn = get_db_connection()
    with conn.cursor() as cursor:
        # Join ke tabel aroma
        sql = """
            SELECT p.*
            FROM parfum p
            LEFT JOIN parfum_aroma pa ON p.id_parfum = pa.id_parfum
            LEFT JOIN aroma a ON pa.aroma_id = a.aroma_id
            WHERE a.nama_aroma LIKE %s
            GROUP BY p.id_parfum
        """
        cursor.execute(sql, (f"%{aroma_name}%",))
        parfums = cursor.fetchall()
    conn.close()
    return jsonify(parfums)

# REKOMENDASI PARFUM MENGGUNAKAN CBF + COSINE SIMILARITY
@app.route("/rekomendasi_parfum", methods=["POST"])
def rekomendasi_parfum():
    data = request.json
    aroma_input = data.get("aroma")
    konsentrasi_input = data.get("konsentrasi")
    range_umur_input = data.get("range_umur")
    ketahanan_input = data.get("ketahanan")
    occasion_input = data.get("occasion")
    gender_input = data.get("gender")
    harga_input = float(data.get("harga"))

    conn = get_db_connection()
    with conn.cursor() as cursor:
        cursor.execute("SELECT * FROM parfum")
        parfums = cursor.fetchall()

        cursor.execute("""
            SELECT pa.id_parfum,
                   GROUP_CONCAT(a.nama_aroma SEPARATOR ',') AS all_aroma
            FROM parfum_aroma pa
            JOIN aroma a ON pa.aroma_id = a.aroma_id
            GROUP BY pa.id_parfum
        """)
        aroma_map = {row['id_parfum']: row['all_aroma'] or '' for row in cursor.fetchall()}
    conn.close()

    def safe_decode_list(raw):
        if not raw:
            return []
        raw = raw.strip()
        if raw.startswith('[') and raw.endswith(']'):
            try:
                parsed = json.loads(raw)
                if isinstance(parsed, list):
                    return [str(x).strip() for x in parsed if str(x).strip()]
            except:
                pass
        return [x.strip() for x in raw.split(',') if x.strip()]

    def get_aroma_for_parfum(p):
        aroma_csv = aroma_map.get(p['id_parfum'], '')
        if not aroma_csv or aroma_csv.strip() == '':
            aroma_csv = p.get('aroma', '') or ''
        return aroma_csv.strip().lower()

    # User aroma -> list untuk matching
    if isinstance(aroma_input, list):
        user_aromas = [a.lower().strip() for a in aroma_input]
    else:
        user_aromas = [a.lower().strip() for a in (aroma_input or "").split(",") if a.strip()]

    user_occasion = (occasion_input or "").lower().strip()
    user_gender = (gender_input or "").lower().strip()
    user_ketahanan = (ketahanan_input or "").lower().strip()

    # === FILTER AWAL: Hanya parfum yang relevan ===
    # Filter budget (toleransi 30%)
    toleransi = 0.3
    max_harga = harga_input * (1 + toleransi)
    
    candidates = []
    for p in parfums:
        # Filter harga
        if float(p['harga']) > max_harga:
            continue
        
        # Filter gender (harus cocok atau unisex)
        parfum_gender = (p.get('gender') or '').lower().strip()
        if user_gender and parfum_gender:
            if user_gender != 'unisex' and parfum_gender != 'unisex':
                if user_gender != parfum_gender:
                    continue
        
        candidates.append(p)
    
    # Jika tidak ada kandidat, gunakan semua parfum
    if not candidates:
        candidates = parfums

    # === SCORING SYSTEM ===
    scored_parfums = []
    
    for p in candidates:
        score = 0
        parfum_aroma = get_aroma_for_parfum(p)
        parfum_occasion = (p.get('occasion') or '').lower().strip()
        parfum_ketahanan = (p.get('ketahanan') or '').lower().strip()
        parfum_konsentrasi = (p.get('konsentrasi') or '').lower().strip()
        parfum_range_umur = (p.get('range_umur') or '').lower().strip()
        
        # 1. AROMA MATCHING (Bobot: 40 poin max)
        aroma_matches = 0
        for user_aroma in user_aromas:
            if user_aroma in parfum_aroma:
                aroma_matches += 1
        
        if user_aromas:
            aroma_score = (aroma_matches / len(user_aromas)) * 40
            score += aroma_score
        
        # 2. OCCASION MATCHING (Bobot: 25 poin)
        # Definisi occasion yang berlawanan
        occasion_conflicts = {
            'malam': ['siang', 'pagi', 'daily'],
            'siang': ['malam', 'evening', 'night'],
            'pagi': ['malam', 'evening', 'night'],
            'daily': ['malam', 'evening', 'night', 'formal'],
            'formal': ['casual', 'daily', 'santai'],
            'casual': ['formal'],
            'santai': ['formal']
        }
        
        if user_occasion and parfum_occasion:
            if user_occasion == parfum_occasion:
                score += 25  # Perfect match
            elif user_occasion in parfum_occasion or parfum_occasion in user_occasion:
                score += 20  # Partial match
            else:
                # Cek konflik
                conflicts = occasion_conflicts.get(user_occasion, [])
                is_conflict = any(c in parfum_occasion for c in conflicts)
                if is_conflict:
                    score -= 15  # Penalti untuk konflik
                else:
                    score += 10  # Netral
        
        # 3. KETAHANAN MATCHING (Bobot: 15 poin)
        if user_ketahanan and parfum_ketahanan:
            if user_ketahanan == parfum_ketahanan:
                score += 15
            elif user_ketahanan in parfum_ketahanan or parfum_ketahanan in user_ketahanan:
                score += 10
        
        # 4. KONSENTRASI MATCHING (Bobot: 10 poin)
        user_konsentrasi = (konsentrasi_input or '').lower().strip()
        if user_konsentrasi and parfum_konsentrasi:
            if user_konsentrasi == parfum_konsentrasi:
                score += 10
            elif user_konsentrasi in parfum_konsentrasi or parfum_konsentrasi in user_konsentrasi:
                score += 5
        
        # 5. RANGE UMUR MATCHING (Bobot: 5 poin)
        user_range_umur = (range_umur_input or '').lower().strip()
        if user_range_umur and parfum_range_umur:
            if user_range_umur == parfum_range_umur:
                score += 5
            elif user_range_umur in parfum_range_umur or parfum_range_umur in user_range_umur:
                score += 3
        
        # 6. HARGA PROXIMITY (Bobot: 5 poin)
        harga_parfum = float(p['harga'])
        harga_ratio = abs(harga_parfum - harga_input) / harga_input if harga_input > 0 else 0
        if harga_ratio <= 0.1:
            score += 5  # Sangat dekat
        elif harga_ratio <= 0.2:
            score += 3
        elif harga_ratio <= 0.3:
            score += 1
        
        scored_parfums.append({
            'parfum': p,
            'score': score,
            'aroma_csv': parfum_aroma
        })
    
    # Sort by score descending
    scored_parfums.sort(key=lambda x: x['score'], reverse=True)
    
    # Ambil top 10
    top_parfums = scored_parfums[:10]
    
    # Hitung max score untuk persentase
    max_score = max(sp['score'] for sp in top_parfums) if top_parfums else 1
    if max_score <= 0:
        max_score = 1

    rekomendasi = []
    for sp in top_parfums:
        p = sp['parfum']
        aroma_csv = sp['aroma_csv']
        
        # Hitung match percentage (normalize to 0-100)
        match_pct = int(round((sp['score'] / 100) * 100))  # Score max adalah ~100
        match_pct = min(100, max(0, match_pct))  # Clamp 0-100
        
        rekomendasi.append({
            "id_parfum": p["id_parfum"],
            "nama_parfum": p["nama_parfum"],
            "merk_parfum": p["merk_parfum"],
            "konsentrasi": p["konsentrasi"],
            "ukuran": p["ukuran"],
            "harga": p["harga"],
            "gender": p["gender"],
            "range_umur": p["range_umur"],
            "ketahanan": p["ketahanan"],
            "occasion": p["occasion"],
            "image_url": p["image_url"],
            "description": p["description"],
            "aroma": aroma_csv,
            "top_notes": None,
            "middle_notes": None,
            "base_notes": None,
            "website": p.get("website") or "",
            "marketplace_links": safe_decode_list(p.get("marketplace_links")),
            "offline_store": safe_decode_list(p.get("offline_store")),
            "match_percentage": match_pct
        })

    return jsonify(rekomendasi)

# ============= TAMBAHKAN INI DI AKHIR FILE =============
if __name__ == "__main__":
    app.run(debug=True, host="0.0.0.0", port=5000)

