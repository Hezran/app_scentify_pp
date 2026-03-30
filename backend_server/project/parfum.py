from datetime import datetime
from utils.database import db

class Parfum(db.Model):
    __tablename__ = 'parfums'

    id = db.Column(db.Integer, primary_key=True)
    brand = db.Column(db.String(100), nullable=False)
    nama = db.Column(db.String(100), nullable=False)
    tipe = db.Column(db.String(100))  # Contoh: "Sauvage", "No. 5", dll
    konsentrasi = db.Column(db.Enum('EDT', 'EDP', 'Parfum', 'EDC', name='konsentrasi_enum'), nullable=False)
    harga_rata = db.Column(db.Float)
    daya_tahan = db.Column(db.Integer)  # Dalam jam
    proyeksi = db.Column(db.Integer)   # Skala 1-10
    deskripsi = db.Column(db.Text)
    gambar_url = db.Column(db.String(255))
    created_at = db.Column(db.DateTime, default=datetime.utcnow)
    updated_at = db.Column(db.DateTime, default=datetime.utcnow, onupdate=datetime.utcnow)

    # Relasi dengan karakteristik
    karakteristiks = db.relationship('ParfumKarakteristik', backref='parfum', lazy=True)
    # Relasi dengan notes
    notes = db.relationship('ParfumNote', backref='parfum', lazy=True)

    @classmethod
    def create(cls, data):
        """Membuat parfum baru"""
        parfum = cls(
            brand=data['brand'],
            nama=data['nama'],
            tipe=data.get('tipe'),
            konsentrasi=data['konsentrasi'],
            harga_rata=data.get('harga_rata'),
            daya_tahan=data.get('daya_tahan'),
            proyeksi=data.get('proyeksi'),
            deskripsi=data.get('deskripsi'),
            gambar_url=data.get('gambar_url')
        )
        db.session.add(parfum)
        db.session.commit()
        return parfum

    @classmethod
    def get_all(cls):
        """Mendapatkan semua parfum"""
        return cls.query.all()

    @classmethod
    def get_by_id(cls, parfum_id):
        """Mendapatkan parfum berdasarkan ID"""
        return cls.query.get(parfum_id)

    @classmethod
    def get_by_brand(cls, brand):
        """Mendapatkan parfum berdasarkan brand"""
        return cls.query.filter_by(brand=brand).all()

    @classmethod
    def get_with_characteristics(cls):
        """Mendapatkan parfum beserta karakteristiknya"""
        return cls.query.options(db.joinedload(cls.karakteristiks)).all()

    @classmethod
    def search(cls, keyword):
        """Mencari parfum berdasarkan keyword"""
        return cls.query.filter(
            (cls.brand.ilike(f'%{keyword}%')) |
            (cls.nama.ilike(f'%{keyword}%')) |
            (cls.tipe.ilike(f'%{keyword}%'))
        ).all()

    @classmethod
    def filter_by_kriteria(cls, kriteria):
        """Filter parfum berdasarkan kriteria tertentu"""
        query = cls.query
        
        if 'konsentrasi' in kriteria:
            query = query.filter_by(konsentrasi=kriteria['konsentrasi'])
        
        if 'min_harga' in kriteria:
            query = query.filter(cls.harga_rata >= kriteria['min_harga'])
        
        if 'max_harga' in kriteria:
            query = query.filter(cls.harga_rata <= kriteria['max_harga'])
        
        return query.all()

    def to_dict(self):
        """Mengubah objek parfum menjadi dictionary"""
        return {
            'id': self.id,
            'brand': self.brand,
            'nama': self.nama,
            'tipe': self.tipe,
            'konsentrasi': self.konsentrasi,
            'harga_rata': self.harga_rata,
            'daya_tahan': self.daya_tahan,
            'proyeksi': self.proyeksi,
            'deskripsi': self.deskripsi,
            'gambar_url': self.gambar_url,
            'karakteristiks': [k.to_dict() for k in self.karakteristiks],
            'notes': [n.to_dict() for n in self.notes],
            'created_at': self.created_at.isoformat() if self.created_at else None,
            'updated_at': self.updated_at.isoformat() if self.updated_at else None
        }

    def update(self, data):
        """Memperbarui data parfum"""
        for key, value in data.items():
            if hasattr(self, key):
                setattr(self, key, value)
        db.session.commit()
        return self

    def delete(self):
        """Menghapus parfum"""
        db.session.delete(self)
        db.session.commit()


class ParfumKarakteristik(db.Model):
    __tablename__ = 'parfum_karakteristiks'

    id = db.Column(db.Integer, primary_key=True)
    parfum_id = db.Column(db.Integer, db.ForeignKey('parfums.id'), nullable=False)
    karakteristik_id = db.Column(db.Integer, db.ForeignKey('karakteristik_parfum.karakteristik_id'), nullable=False)
    intensity = db.Column(db.Float, default=1.0)  # Skala 0-1

    def to_dict(self):
        return {
            'karakteristik_id': self.karakteristik_id,
            'intensity': self.intensity
        }


class KarakteristikParfum(db.Model):
    __tablename__ = 'karakteristik_parfum'

    karakteristik_id = db.Column(db.Integer, primary_key=True)
    nama = db.Column(db.String(50), unique=True, nullable=False)
    kategori = db.Column(db.String(50))  # 'aroma', 'konsentrasi', dll
    deskripsi = db.Column(db.Text)

    def to_dict(self):
        return {
            'id': self.karakteristik_id,
            'nama': self.nama,
            'kategori': self.kategori,
            'deskripsi': self.deskripsi
        }


class ParfumNote(db.Model):
    __tablename__ = 'parfum_notes'

    id = db.Column(db.Integer, primary_key=True)
    parfum_id = db.Column(db.Integer, db.ForeignKey('parfums.id'), nullable=False)
    note_id = db.Column(db.Integer, db.ForeignKey('parfum_note_items.id'), nullable=False)
    kategori_note = db.Column(db.Enum('Top', 'Middle', 'Base', name='note_kategori_enum'))


class ParfumNoteItem(db.Model):
    __tablename__ = 'parfum_note_items'

    id = db.Column(db.Integer, primary_key=True)
    nama = db.Column(db.String(50), unique=True, nullable=False)
    deskripsi = db.Column(db.Text)

    def to_dict(self):
        return {
            'id': self.id,
            'nama': self.nama,
            'deskripsi': self.deskripsi
        }