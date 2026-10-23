import SwiftUI

// MARK: - Login View
struct LoginView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @State private var showingSignUp = false
    
    var body: some View {
        ZStack {
            Color.blue.opacity(0.1).ignoresSafeArea()
            
            VStack(spacing: 30) {
                // Header
                VStack(spacing: 20) {
                    Image(systemName: "leaf.arrow.circlepath")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 60, height: 60)
                        .foregroundColor(.green)
                    
                    Text("Welcome Back")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Sign in to continue your recovery journey")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                }
                
                // Login Form
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("Enter your email", text: $authViewModel.email)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        SecureField("Enter your password", text: $authViewModel.password)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    
                    if !authViewModel.errorMessage.isEmpty {
                        Text(authViewModel.errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                    }
                    
                    Button(action: {
                        authViewModel.signIn()
                    }) {
                        HStack {
                            if authViewModel.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .foregroundColor(.white)
                            } else {
                                Text("Sign In")
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .cornerRadius(12)
                    }
                    .disabled(authViewModel.isLoading || authViewModel.email.isEmpty || authViewModel.password.isEmpty)
                }
                .padding(.horizontal, 30)
                
                // Sign Up Link
                HStack {
                    Text("Don't have an account?")
                        .foregroundColor(.secondary)
                    
                    Button("Sign Up") {
                        showingSignUp = true
                    }
                    .foregroundColor(.blue)
                    .fontWeight(.medium)
                }
                .font(.subheadline)
                
                Spacer()
            }
            .padding(.top, 50)
        }
        .sheet(isPresented: $showingSignUp) {
            SignUpView()
        }
    }
}

// MARK: - Sign Up View
struct SignUpView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ZStack {
            Color.blue.opacity(0.1).ignoresSafeArea()
            
            VStack(spacing: 30) {
                // Header
                VStack(spacing: 20) {
                    Image(systemName: "leaf.arrow.circlepath")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 60, height: 60)
                        .foregroundColor(.green)
                    
                    Text("Join Resilient Roots")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Create an account to start your recovery journey")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                }
                
                // Sign Up Form
                VStack(spacing: 20) {
                    HStack(spacing: 15) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("First Name")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            TextField("First name", text: $authViewModel.firstName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Last Name")
                                .font(.subheadline)
                                .fontWeight(.medium)
                            
                            TextField("Last name", text: $authViewModel.lastName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        TextField("Enter your email", text: $authViewModel.email)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        SecureField("Create a password", text: $authViewModel.password)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    
                    if !authViewModel.errorMessage.isEmpty {
                        Text(authViewModel.errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                    }
                    
                    Button(action: {
                        authViewModel.signUp()
                    }) {
                        HStack {
                            if authViewModel.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .foregroundColor(.white)
                            } else {
                                Text("Create Account")
                            }
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(Color.blue)
                        .cornerRadius(12)
                    }
                    .disabled(authViewModel.isLoading || authViewModel.email.isEmpty || authViewModel.password.isEmpty || authViewModel.firstName.isEmpty || authViewModel.lastName.isEmpty)
                }
                .padding(.horizontal, 30)
                
                // Sign In Link
                HStack {
                    Text("Already have an account?")
                        .foregroundColor(.secondary)
                    
                    Button("Sign In") {
                        dismiss()
                    }
                    .foregroundColor(.blue)
                    .fontWeight(.medium)
                }
                .font(.subheadline)
                
                Spacer()
            }
            .padding(.top, 50)
        }
        .navigationBarHidden(true)
    }
}

// MARK: - Auth Container View
struct AuthContainerView: View {
    @StateObject private var supabaseService = SupabaseService.shared
    @State private var showingSplash = true
    
    var body: some View {
        Group {
            if showingSplash {
                SplashView()
                    .onAppear {
                        // Show splash for 2 seconds, then check auth
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            supabaseService.checkSession()
                            showingSplash = false
                        }
                    }
            } else {
                // DEMO MODE: go straight to ContentView.
                // To re-enable login, replace ContentView() with the switch block below.
                ContentView()

                /* Full auth flow (re-enable after demo):
                switch supabaseService.authState {
                case .loading:
                    SplashView()
                case .authenticated:
                    ContentView()
                case .unauthenticated:
                    LoginView()
                case .error(let message):
                    VStack {
                        Text("Error: \(message)")
                            .foregroundColor(.red)
                        Button("Retry") {
                            supabaseService.checkSession()
                        }
                    }
                }
                */
            }
        }
    }
} 
