from flask_sqlalchemy import SQLAlchemy

db = SQLAlchemy()

class User(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    nama = db.Column(db.String(100))
    gender = db.Column(db.String(10))
    usia = db.Column(db.String(50))  # Contoh: "18 - 25"

    preferences = db.relationship('UserPreference', backref='user', uselist=False)
    aroma_preferences = db.relationship('UserAromaPreference', backref='user')

class UserPreference(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.Integer, db.ForeignKey('user.id'))
    frekuensi = db.Column(db.String(50))
    lokasi = db.Column(db.String(50))

class Aroma(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    nama = db.Column(db.String(50))

class Parfum(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    nama = db.Column(db.String(100))
    deskripsi = db.Column(db.Text)
    aroma = db.relationship('ParfumAroma', backref='parfum')

class ParfumAroma(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    parfum_id = db.Column(db.Integer, db.ForeignKey('parfum.id'))
    aroma_id = db.Column(db.Integer, db.ForeignKey('aroma.id'))

class UserAromaPreference(db.Model):
    id = db.Column(db.Integer, primary_key=True)
    user_id = db.Column(db.Integer, db.ForeignKey('user.id'))
    aroma_id = db.Column(db.Integer, db.ForeignKey('aroma.id'))
