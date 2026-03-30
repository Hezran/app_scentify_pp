# services/reco_service.py
import numpy as np
from sklearn.metrics.pairwise import cosine_similarity
from m.parfum import Parfum
from models.user import UserPreferences

class RecommendationService:
    @staticmethod
    def generate_recommendations(user_id, top_n=10):
        # 1. Dapatkan preferensi pengguna
        user_prefs = UserPreferences.get_by_user(user_id)
        user_vector = RecommendationService._create_user_vector(user_prefs)
        
        # 2. Dapatkan semua parfum yang relevan
        all_parfums = Parfum.get_all_with_characteristics()
        
        # 3. Hitung similarity untuk setiap parfum
        recommendations = []
        for parfum in all_parfums:
            parfum_vector = RecommendationService._create_parfum_vector(parfum)
            similarity = cosine_similarity([user_vector], [parfum_vector])[0][0]
            
            # Skip parfum yang sudah dimiliki user
            if not UserCollection.exists(user_id, parfum.id):
                recommendations.append({
                    'parfum_id': parfum.id,
                    'similarity_score': similarity,
                    'parfum_data': parfum.to_dict()
                })
        
        # 4. Urutkan dan ambil top N
        recommendations.sort(key=lambda x: x['similarity_score'], reverse=True)
        return recommendations[:top_n]
    
    @staticmethod
    def _create_user_vector(preferences):
        # Buat vektor preferensi pengguna
        pass
    
    @staticmethod
    def _create_parfum_vector(parfum):
        # Buat vektor karakteristik parfum
        pass