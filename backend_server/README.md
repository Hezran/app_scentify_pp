# SCENTIFY - Perfume Recommendation App & Management System

SCENTIFY is a comprehensive Flask-based web application and API designed to manage perfume catalogs and provide intelligent, personalized perfume recommendations. It uses Content-Based Filtering (CBF) and Cosine Similarity to suggest the best perfumes to users based on their preferences such as scent, occasion, budget, and demographic.

## 🌟 Key Features

### 1. Advanced Recommendation Engine
*   **Content-Based Filtering (CBF)**: Recommends perfumes based on item attributes.
*   **Cosine Similarity**: Calculates the exact match similarity between user preferences and perfume characteristics.
*   **Weighted Scoring System**: Prioritizes different attributes during recommendation:
    *   Aroma (40%)
    *   Occasion (15%)
    *   Gender & Longevity (10% each)
    *   Concentration & Price Proximity (10% each)
    *   Age Range (5%)

### 2. Comprehensive Perfume Management (Admin/Staff)
*   **CRUD Operations**: Full dashboard to Create, Read, Update, and Delete perfume listings.
*   **Dynamic Links**: Support for multiple marketplace links and offline store locations stored as JSON.
*   **Official Website Field**: Smart toggling allowing admins to mark missing official websites explicitly to ensure clean data representation.

### 3. Secure Firebase Authentication
*   **Registration & Login**: Securely handles user credentials using Google Identity Toolkit.
*   **Session Management**: Protects administrative routes with custom session handling and `@login_required` decorators.
*   **Profile Management**: Update user profile information integrated directly with Firebase Auth.

### 4. RESTful API Endpoints
*   `/api/parfum`: Fetch the entire perfume catalog.
*   `/api/parfum/brand/<brand_name>`: Search perfumes by specific brand.
*   `/api/parfum/aroma/<aroma_name>`: Search perfumes containing specific scent profiles.
*   `/rekomendasi_parfum`: POST endpoint evaluating a user's complex criteria to return a ranked list of matched perfumes.

## 🛠️ Technology Stack

*   **Backend Framework**: Python / Flask
*   **Database**: MySQL (accessed via `pymysql`)
*   **Authentication**: Firebase Admin SDK & Firebase REST API
*   **Machine Learning / Logic**: `scikit-learn` (Cosine Similarity, CountVectorizer), `numpy`
*   **Frontend Templating**: HTML/CSS/JS with Jinja2 Templates
*   **Cross-Origin**: `flask-cors`

## 🚀 Setup Instructions

### 1. Prerequisites
*   Python 3.8+
*   MySQL Server running locally or remotely (create a database named `parfum_app1`)
*   A Firebase project with Authentication enabled

### 2. Installation Steps

1.  **Clone the repository**:
    ```bash
    git clone <your-repo-url>
    cd backend_pui
    ```

2.  **Create and activate a virtual environment** (Recommended):
    ```bash
    python -m venv .venv
    # On Windows:
    .venv\Scripts\activate
    # On Mac/Linux:
    source .venv/bin/activate
    ```

3.  **Install dependencies**:
    ```bash
    pip install -r requirements.txt
    ```

4.  **Database Configuration**:
    *   Import your SQL schema into the `parfum_app1` database.
    *   Ensure your MySQL credentials in `app.py` match your local setup configuration.

5.  **Firebase Setup**:
    *   Download your Firebase Admin SDK Private Key JSON file.
    *   Save it in the `project/` directory as `firebase_admin.json`.
    *   Update `FIREBASE_API_KEY` in `app.py` if necessary for REST Auth.

6.  **Run the application**:
    ```bash
    python project/app.py
    # or
    flask run
    ```
    The application will run on `http://127.0.0.1:5000/`.

## 📂 Project Structure

*   `project/app.py` - Core application logic, routing, ML scoring, and database interactions.
*   `project/templates/` - Jinja2 HTML views for the dashboard and authentication.
*   `project/firebase_admin.json` - Firebase credentials (DO NOT commit this file to public repositories).
*   `WEBSITE_FIELD_FEATURE.md` - Technical documentation of granular website field feature tracking.
