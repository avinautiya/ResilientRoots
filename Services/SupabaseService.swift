import Foundation
import SwiftUI

// MARK: - Supabase Configuration
struct SupabaseConfig {
    static let supabaseURL = "https://tksxnnxjsuykjkpvvxwd.supabase.com"
    static let supabaseAnonKey = "sb_publishable_sRcnN9GVoBWojsNrb3uggw_68D5sxhZ"
}

// MARK: - User Model
struct User: Codable, Identifiable {
    let id: String
    let email: String
    let firstName: String?
    let lastName: String?
    let createdAt: Date
    
    enum CodingKeys: String, CodingKey {
        case id
        case email
        case firstName = "first_name"
        case lastName = "last_name"
        case createdAt = "created_at"
    }
}

// MARK: - Supabase Auth Response Models
struct SupabaseAuthResponse: Codable {
    // Password grant responses
    let accessToken: String?
    let tokenType: String?
    let expiresIn: Int?
    let refreshToken: String?
    let user: SupabaseUser?
    
    // Sign-up responses can also include a session object or only a user
    let session: SupabaseSession?
    
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
        case refreshToken = "refresh_token"
        case user
        case session
    }
}

struct SupabaseSession: Codable {
    let accessToken: String?
    let tokenType: String?
    let expiresIn: Int?
    let refreshToken: String?
    let user: SupabaseUser?
    
    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case tokenType = "token_type"
        case expiresIn = "expires_in"
        case refreshToken = "refresh_token"
        case user
    }
}

struct SupabaseUser: Codable {
    let id: String
    let email: String
    let userMetadata: UserMetadata?
    let createdAt: String
    
    enum CodingKeys: String, CodingKey {
        case id
        case email
        case userMetadata = "user_metadata"
        case createdAt = "created_at"
    }
}

// MARK: - Supabase Error Models
struct SupabaseAPIErrorEnvelope: Codable {
    let error: SupabaseAPIErrorDetail?
    let errorDescription: String?
    
    enum CodingKeys: String, CodingKey {
        case error
        case errorDescription = "error_description"
    }
}

struct SupabaseAPIErrorDetail: Codable {
    let message: String?
}

struct UserMetadata: Codable {
    let firstName: String?
    let lastName: String?
    
    enum CodingKeys: String, CodingKey {
        case firstName = "first_name"
        case lastName = "last_name"
    }
}

// MARK: - Authentication State
enum AuthState {
    case loading
    case authenticated(User)
    case unauthenticated
    case error(String)
}

// MARK: - Supabase Service
class SupabaseService: ObservableObject {
    static let shared = SupabaseService()
    
    @Published var authState: AuthState = .loading
    @Published var currentUser: User?
    
    private let baseURL: String
    private let anonKey: String
    
    private init() {
        self.baseURL = SupabaseConfig.supabaseURL
        self.anonKey = SupabaseConfig.supabaseAnonKey
    }
    
    // MARK: - Authentication Methods
    
    func signUp(email: String, password: String, firstName: String, lastName: String, completion: @escaping (Result<User, Error>) -> Void) {
        let url = URL(string: "\(baseURL)/auth/v1/signup")!
        var request = URLRequest(url: url)
        
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        
        let body: [String: Any] = [
            "email": email,
            "password": password,
            "data": [
                "first_name": firstName,
                "last_name": lastName
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            completion(.failure(error))
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(.failure(error))
                    return
                }
                
                guard let data = data else {
                    completion(.failure(NSError(domain: "No data", code: -1)))
                    return
                }
                
                do {
                    let authResponse = try JSONDecoder().decode(SupabaseAuthResponse.self, from: data)
                    let supaUser = authResponse.user ?? authResponse.session?.user
                    if let supaUser = supaUser {
                        let user = User(
                            id: supaUser.id,
                            email: supaUser.email,
                            firstName: supaUser.userMetadata?.firstName,
                            lastName: supaUser.userMetadata?.lastName,
                            createdAt: Date()
                        )
                        self.currentUser = user
                        self.authState = .authenticated(user)
                        completion(.success(user))
                    } else {
                        // Likely email confirmation required: Supabase returns no session
                        let message = "Check your email to confirm your account, then sign in."
                        self.authState = .unauthenticated
                        completion(.failure(NSError(domain: "Supabase", code: 0, userInfo: [NSLocalizedDescriptionKey: message])))
                    }
                } catch {
                    // Try to parse Supabase error envelope
                    if let apiError = try? JSONDecoder().decode(SupabaseAPIErrorEnvelope.self, from: data) {
                        let msg = apiError.error?.message ?? apiError.errorDescription ?? error.localizedDescription
                        completion(.failure(NSError(domain: "Supabase", code: 0, userInfo: [NSLocalizedDescriptionKey: msg])))
                    } else {
                        if let rawResponse = String(data: data, encoding: .utf8) { print("Raw Supabase response: \(rawResponse)") }
                        completion(.failure(error))
                    }
                }
            }
        }.resume()
    }
    
    func signIn(email: String, password: String, completion: @escaping (Result<User, Error>) -> Void) {
        let url = URL(string: "\(baseURL)/auth/v1/token?grant_type=password")!
        var request = URLRequest(url: url)
        
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(anonKey)", forHTTPHeaderField: "Authorization")
        
        let body: [String: String] = [
            "email": email,
            "password": password
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            completion(.failure(error))
            return
        }
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(.failure(error))
                    return
                }
                
                guard let data = data else {
                    completion(.failure(NSError(domain: "No data", code: -1)))
                    return
                }
                
                do {
                    let authResponse = try JSONDecoder().decode(SupabaseAuthResponse.self, from: data)
                    let supaUser = authResponse.user ?? authResponse.session?.user
                    if let supaUser = supaUser {
                        let user = User(
                            id: supaUser.id,
                            email: supaUser.email,
                            firstName: supaUser.userMetadata?.firstName,
                            lastName: supaUser.userMetadata?.lastName,
                            createdAt: Date()
                        )
                        self.currentUser = user
                        self.authState = .authenticated(user)
                        completion(.success(user))
                    } else {
                        // Password grant should return a session; if not, show a helpful error
                        let message = "Sign-in failed. Please verify your credentials or confirm your email."
                        self.authState = .unauthenticated
                        completion(.failure(NSError(domain: "Supabase", code: 0, userInfo: [NSLocalizedDescriptionKey: message])))
                    }
                } catch {
                    if let apiError = try? JSONDecoder().decode(SupabaseAPIErrorEnvelope.self, from: data) {
                        let msg = apiError.error?.message ?? apiError.errorDescription ?? error.localizedDescription
                        completion(.failure(NSError(domain: "Supabase", code: 0, userInfo: [NSLocalizedDescriptionKey: msg])))
                    } else {
                        if let rawResponse = String(data: data, encoding: .utf8) { print("Raw Supabase response: \(rawResponse)") }
                        completion(.failure(error))
                    }
                }
            }
        }.resume()
    }
    
    func signOut() {
        // Clear local session
        UserDefaults.standard.removeObject(forKey: "supabase_session")
        currentUser = nil
        authState = .unauthenticated
    }
    
    func checkSession() {
        // Check if user has a valid session
        if let sessionData = UserDefaults.standard.data(forKey: "supabase_session"),
           let user = try? JSONDecoder().decode(User.self, from: sessionData) {
            currentUser = user
            authState = .authenticated(user)
        } else {
            authState = .unauthenticated
        }
    }
    
    func saveSession(_ user: User) {
        if let userData = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(userData, forKey: "supabase_session")
        }
    }
}

// MARK: - Authentication View Models
class AuthViewModel: ObservableObject {
    @Published var email = ""
    @Published var password = ""
    @Published var firstName = ""
    @Published var lastName = ""
    @Published var isLoading = false
    @Published var errorMessage = ""
    
    private let supabaseService = SupabaseService.shared
    
    func signIn() {
        isLoading = true
        errorMessage = ""
        
        supabaseService.signIn(email: email, password: password) { result in
            DispatchQueue.main.async {
                self.isLoading = false
                switch result {
                case .success(let user):
                    self.supabaseService.saveSession(user)
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    func signUp() {
        isLoading = true
        errorMessage = ""
        
        supabaseService.signUp(email: email, password: password, firstName: firstName, lastName: lastName) { result in
            DispatchQueue.main.async {
                self.isLoading = false
                switch result {
                case .success(let user):
                    self.supabaseService.saveSession(user)
                case .failure(let error):
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    func signOut() {
        supabaseService.signOut()
    }
} 
