import SwiftUI

// MARK: - Login View
struct LoginView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @State private var showingSignUp = false
    
    var body: some View {
        ZStack {
            AppPalette.paper.ignoresSafeArea()
            
            VStack(spacing: 30) {
                // Header
                VStack(spacing: 20) {
                    Image(systemName: "leaf.arrow.circlepath")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 60, height: 60)
                        .foregroundColor(AppPalette.ink)
                    
                    Text("Welcome Back")
                        .font(AppType.heading(30))
                        .fontWeight(.bold)
                    
                    Text("Sign in to continue your recovery journey")
                        .font(.system(.headline, design: .default))
                        .multilineTextAlignment(.center)
                        .foregroundColor(AppPalette.ink)
                        .padding(.horizontal)
                }
                
                // Login Form
                VStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.system(.subheadline, design: .default))
                            .fontWeight(.medium)
                        
                        TextField("Enter your email", text: $authViewModel.email)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.system(.subheadline, design: .default))
                            .fontWeight(.medium)
                        
                        SecureField("Enter your password", text: $authViewModel.password)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    
                    if !authViewModel.errorMessage.isEmpty {
                        Text(authViewModel.errorMessage)
                            .foregroundColor(AppPalette.ink)
                            .font(.system(.caption, design: .monospaced))
                            .multilineTextAlignment(.center)
                    }
                    
                    Button(action: {
                        authViewModel.signIn()
                    }) {
                        HStack {
                            if authViewModel.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .foregroundColor(AppPalette.paper)
                            } else {
                                Text("Sign In")
                            }
                        }
                        .foregroundColor(AppPalette.paper)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppPalette.ink)
                        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                    }
                    .disabled(authViewModel.isLoading || authViewModel.email.isEmpty || authViewModel.password.isEmpty)
                }
                .padding(.horizontal, 30)
                
                // Sign Up Link
                HStack {
                    Text("Don't have an account?")
                        .foregroundColor(AppPalette.ink)
                    
                    Button("Sign Up") {
                        showingSignUp = true
                    }
                    .foregroundColor(AppPalette.ink)
                    .fontWeight(.medium)
                }
                .font(.system(.subheadline, design: .default))
                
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
            AppPalette.paper.ignoresSafeArea()
            
            VStack(spacing: 30) {
                // Header
                VStack(spacing: 20) {
                    Image(systemName: "leaf.arrow.circlepath")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 60, height: 60)
                        .foregroundColor(AppPalette.ink)
                    
                    Text("Join Resilient Roots")
                        .font(AppType.heading(30))
                        .fontWeight(.bold)
                    
                    Text("Create an account to start your recovery journey")
                        .font(.system(.headline, design: .default))
                        .multilineTextAlignment(.center)
                        .foregroundColor(AppPalette.ink)
                        .padding(.horizontal)
                }
                
                // Sign Up Form
                VStack(spacing: 20) {
                    HStack(spacing: 15) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("First Name")
                                .font(.system(.subheadline, design: .default))
                                .fontWeight(.medium)
                            
                            TextField("First name", text: $authViewModel.firstName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Last Name")
                                .font(.system(.subheadline, design: .default))
                                .fontWeight(.medium)
                            
                            TextField("Last name", text: $authViewModel.lastName)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Email")
                            .font(.system(.subheadline, design: .default))
                            .fontWeight(.medium)
                        
                        TextField("Enter your email", text: $authViewModel.email)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Password")
                            .font(.system(.subheadline, design: .default))
                            .fontWeight(.medium)
                        
                        SecureField("Create a password", text: $authViewModel.password)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                    }
                    
                    if !authViewModel.errorMessage.isEmpty {
                        Text(authViewModel.errorMessage)
                            .foregroundColor(AppPalette.ink)
                            .font(.system(.caption, design: .monospaced))
                            .multilineTextAlignment(.center)
                    }
                    
                    Button(action: {
                        authViewModel.signUp()
                    }) {
                        HStack {
                            if authViewModel.isLoading {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .foregroundColor(AppPalette.paper)
                            } else {
                                Text("Create Account")
                            }
                        }
                        .foregroundColor(AppPalette.paper)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(AppPalette.ink)
                        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppPalette.ink, lineWidth: AppPalette.rule))
                    }
                    .disabled(authViewModel.isLoading || authViewModel.email.isEmpty || authViewModel.password.isEmpty || authViewModel.firstName.isEmpty || authViewModel.lastName.isEmpty)
                }
                .padding(.horizontal, 30)
                
                // Sign In Link
                HStack {
                    Text("Already have an account?")
                        .foregroundColor(AppPalette.ink)
                    
                    Button("Sign In") {
                        dismiss()
                    }
                    .foregroundColor(AppPalette.ink)
                    .fontWeight(.medium)
                }
                .font(.system(.subheadline, design: .default))
                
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
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false
    
    var body: some View {
        Group {
            if !hasSeenWelcome {
                SplashView {
                    supabaseService.checkSession()
                    hasSeenWelcome = true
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
                            .foregroundColor(AppPalette.ink)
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
