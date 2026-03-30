@app.route("/rekomendasi_parfum", methods=["POST"])
def rekomendasi_parfum():
    data = request.json
    aroma_input = data.get("aroma")  # bisa berupa string atau list id aroma
    konsentrasi_input = data.get("konsentrasi")
    range_umur_input = data.get("range_umur")
    gender_input = data.get("gender")
    harga_input = float(data.get("harga"))

    conn = get_db_connection()
    with conn.cursor() as cursor:
        # Ambil semua parfum
        cursor.execute("SELECT * FROM parfum")
        parfums = cursor.fetchall()

        # Ambil semua aroma untuk setiap parfum
        cursor.execute("""
            SELECT pa.id_parfum, GROUP_CONCAT(a.nama_aroma SEPARATOR ' ') as all_aroma
            FROM parfum_aroma pa
            JOIN aroma a ON pa.aroma_id = a.aroma_id
            GROUP BY pa.id_parfum
        """)
        aroma_map = {row['id_parfum']: row['all_aroma'] for row in cursor.fetchall()}

    conn.close()

    # Siapkan fitur untuk setiap parfum
    parfum_features = []
    for p in parfums:
        aroma_str = aroma_map.get(p['id_parfum'], "")
        fitur = f"{aroma_str} {p['konsentrasi']} {p['range_umur']} {p['gender']}"
        parfum_features.append(fitur)

    # Siapkan fitur user (aroma_input bisa berupa string atau list id aroma)
    if isinstance(aroma_input, list):
        # Jika aroma_input adalah list id, ambil nama aroma dari DB
        conn = get_db_connection()
        with conn.cursor() as cursor:
            format_strings = ','.join(['%s'] * len(aroma_input))
            cursor.execute(f"SELECT nama_aroma FROM aroma WHERE aroma_id IN ({format_strings})", tuple(aroma_input))
            nama_aroma = [row['nama_aroma'] for row in cursor.fetchall()]
        conn.close()
        aroma_user = " ".join(nama_aroma)
    else:
        aroma_user = aroma_input or ""

    user_feature = f"{aroma_user} {konsentrasi_input} {range_umur_input} {gender_input}"
    parfum_features.append(user_feature)

    # Vectorizer & similarity
    vectorizer = CountVectorizer()
    feature_matrix = vectorizer.fit_transform(parfum_features)
    cosine_sim = cosine_similarity(feature_matrix)
    sim_scores = cosine_sim[-1][:-1]

    # Penalti harga
    harga_array = np.array([float(p['harga']) for p in parfums])
    harga_diff = np.abs(harga_array - harga_input)
    harga_penalty = harga_diff / harga_array.max() if harga_array.max() > 0 else 0

    final_scores = sim_scores - harga_penalty

    # Top-N rekomendasi
    top_indices = final_scores.argsort()[::-1][:5]
    rekomendasi = [parfums[i] for i in top_indices]

    return jsonify(rekomendasi)
