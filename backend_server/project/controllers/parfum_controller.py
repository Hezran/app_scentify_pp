# controllers/parfum_controller.py
from flask import Blueprint

parfum_bp = Blueprint('parfum', __name__)

@parfum_bp.route('/parfums', methods=['GET', 'POST'])
def manage_parfums():
    # Get list parfum atau tambah parfum baru (admin)
    pass

@parfum_bp.route('/parfums/<int:parfum_id>', methods=['GET', 'PUT', 'DELETE'])
def parfum_detail(parfum_id):
    # Detail, update, atau hapus parfum (admin)
    pass

@parfum_bp.route('/parfums/characteristics', methods=['GET'])
def get_characteristics():
    # Get semua karakteristik parfum
    pass