# Supabase Authentication Setup Guide

## Overview

This guide will help you set up Supabase authentication for your ResilientRoots app. The authentication system includes:

- User registration and login
- Session management
- Profile information storage
- Secure password handling

## Step 1: Create a Supabase Project

1. **Go to [supabase.com](https://supabase.com)**
2. **Sign up or log in** to your account
3. **Create a new project:**
   - Click "New Project"
   - Choose your organization
   - Enter project name: `resilient-roots`
   - Enter database password (save this!)
   - Choose region closest to your users
   - Click "Create new project"

## Step 2: Get Your Project Credentials

1. **Go to Project Settings:**
   - In your Supabase dashboard, click the gear icon (Settings)
   - Select "API" from the sidebar

2. **Copy your credentials:**
   - **Project URL** (looks like: `https://your-project-id.supabase.co`)
   - **Anon/Public Key** (starts with `eyJ...`)

3. **Update the app configuration:**
   - Open `Services/SupabaseService.swift`
   - Replace the placeholder values:

```swift
struct SupabaseConfig {
    static let supabaseURL = "https://your-project-id.supabase.co"
    static let supabaseAnonKey = "your-anon-key-here"
}
```

## Step 3: Configure Authentication Settings

1. **Go to Authentication Settings:**
   - In Supabase dashboard, click "Authentication"
   - Select "Settings" from the sidebar

2. **Configure Site URL:**
   - Add your app's URL (for development: `http://localhost:3000`)
   - Add redirect URLs if needed

3. **Email Templates (Optional):**
   - Customize email templates for confirmation emails
   - Add your app's branding

## Step 4: Set Up Database Schema

1. **Go to SQL Editor:**
   - In Supabase dashboard, click "SQL Editor"
   - Create a new query

2. **Run this SQL to create the users table:**

```sql
-- Create a custom users table to store additional profile information
CREATE TABLE IF NOT EXISTS public.user_profiles (
    id UUID REFERENCES auth.users(id) ON DELETE CASCADE PRIMARY KEY,
    first_name TEXT,
    last_name TEXT,
    email TEXT UNIQUE NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Enable Row Level Security
ALTER TABLE public.user_profiles ENABLE ROW LEVEL SECURITY;

-- Create policies
CREATE POLICY "Users can view own profile" ON public.user_profiles
    FOR SELECT USING (auth.uid() = id);

CREATE POLICY "Users can update own profile" ON public.user_profiles
    FOR UPDATE USING (auth.uid() = id);

CREATE POLICY "Users can insert own profile" ON public.user_profiles
    FOR INSERT WITH CHECK (auth.uid() = id);

-- Create function to handle new user registration
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.user_profiles (id, email, first_name, last_name)
    VALUES (
        NEW.id,
        NEW.email,
        NEW.raw_user_meta_data->>'first_name',
        NEW.raw_user_meta_data->>'last_name'
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Create trigger for new user registration
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
```

## Step 5: Test the Authentication

1. **Build and run your app**
2. **Test the signup flow:**
   - Tap "Sign Up" on the login screen
   - Fill in your details
   - Submit the form
   - Check your email for confirmation

3. **Test the login flow:**
   - Use your credentials to log in
   - Verify you can access the main app
   - Check that your profile appears in Settings

## Step 6: Add Files to Xcode Project

Make sure these files are added to your Xcode project:

1. **Services/SupabaseService.swift**
2. **Views/AuthViews.swift**

To add files:
- Right-click on your project in Xcode
- Select "Add Files to 'ResilientRoots'"
- Select the files above
- Make sure "Add to target" is checked

## Step 7: Configure App Permissions

Add these to your `Info.plist` if not already present:

```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

## Troubleshooting

### Common Issues:

1. **"Invalid API key" error:**
   - Double-check your Supabase URL and anon key
   - Make sure there are no extra spaces

2. **"Network error" or "No data":**
   - Check your internet connection
   - Verify the Supabase URL is correct
   - Check if Supabase is down at [status.supabase.com](https://status.supabase.com)

3. **"User not found" error:**
   - Make sure the user exists in your Supabase auth.users table
   - Check if email confirmation is required

4. **Build errors:**
   - Make sure all files are added to your Xcode project
   - Check that the files are included in your app target

### Debug Tips:

1. **Check Supabase logs:**
   - Go to your Supabase dashboard
   - Click "Logs" to see authentication attempts

2. **Test API directly:**
   - Use tools like Postman to test your Supabase endpoints
   - Verify your credentials work outside the app

3. **Enable verbose logging:**
   - Add print statements in the SupabaseService methods
   - Check Xcode console for error messages

## Security Considerations

1. **Never commit your Supabase keys to version control**
2. **Use environment variables in production**
3. **Enable Row Level Security (RLS) on all tables**
4. **Regularly rotate your API keys**
5. **Monitor authentication logs for suspicious activity**

## Next Steps

Once authentication is working:

1. **Add password reset functionality**
2. **Implement email verification**
3. **Add social login (Google, Apple, etc.)**
4. **Create user-specific data storage**
5. **Add profile editing capabilities**

## Support

If you encounter issues:

1. **Check the [Supabase documentation](https://supabase.com/docs)**
2. **Visit the [Supabase community](https://github.com/supabase/supabase/discussions)**
3. **Review the [Supabase status page](https://status.supabase.com)** 