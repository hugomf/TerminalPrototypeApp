import SwiftUI
import AppKit

// MARK: - Private CoreGraphics API (Used by iTerm2, Terminal.app, WezTerm)
// Dynamic loading of private symbols to avoid linker errors
typealias CGSConnectionID = UInt32
typealias CGSWindowID = UInt32
typealias CGSSetWindowBackgroundBlurRadiusFunc = @convention(c) (CGSConnectionID, CGSWindowID, UInt32) -> Int32
typealias CGSDefaultConnectionForThreadFunc = @convention(c) () -> CGSConnectionID

func CGSSetWindowBackgroundBlurRadius(_ connection: CGSConnectionID, _ windowNumber: CGSWindowID, _ radius: UInt32) -> Int32 {
    guard let handle = dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_NOW),
          let symbol = dlsym(handle, "CGSSetWindowBackgroundBlurRadius") else {
        print("❌ Failed to load CGSSetWindowBackgroundBlurRadius")
        return -1
    }
    let function = unsafeBitCast(symbol, to: CGSSetWindowBackgroundBlurRadiusFunc.self)
    return function(connection, windowNumber, radius)
}

func getConnectionID() -> CGSConnectionID {
    let symbolNames = ["CGSDefaultConnectionForThread", "CGSMainConnectionID", "_CGSDefaultConnection"]
    
    guard let handle = dlopen("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics", RTLD_NOW) else {
        print("❌ Failed to open CoreGraphics framework")
        return 0
    }
    
    for symbolName in symbolNames {
        if let symbol = dlsym(handle, symbolName) {
            let function = unsafeBitCast(symbol, to: CGSDefaultConnectionForThreadFunc.self)
            let connection = function()
            if connection != 0 {
                print("✅ Got connection ID: \(connection)")
                return connection
            }
        }
    }
    
    print("❌ Failed to get valid connection ID")
    return 0
}

// MARK: - Window Configurator with Custom Blur
class WindowBlurManager {
    private var connectionID: CGSConnectionID = 0
    
    init() {
        connectionID = getConnectionID()
    }
    
    func setBlur(for window: NSWindow?, radius: Int) {
        guard let window = window, connectionID != 0 else { return }
        
        // CRITICAL: Window MUST be transparent for blur to work
        window.isOpaque = false
        window.backgroundColor = .clear  // Transparent window background
        window.hasShadow = true
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.styleMask.insert(.fullSizeContentView)
        
        // Apply blur using private API
        let windowNumber = CGSWindowID(window.windowNumber)
        let result = CGSSetWindowBackgroundBlurRadius(connectionID, windowNumber, UInt32(radius))
        
        print("🔄 Blur radius=\(radius), result=\(result)")
        
        // Force redraw
        window.invalidateShadow()
        window.contentView?.needsDisplay = true
    }
}

// MARK: - Window Access Helper
struct WindowAccessor: NSViewRepresentable {
    @Binding var window: NSWindow?
    
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            self.window = view.window
        }
        return view
    }
    
    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            self.window = nsView.window
        }
    }
}

// MARK: - Main Content View
struct ContentView: View {
    @State private var blurManager = WindowBlurManager()
    @State private var window: NSWindow?
    @State private var terminalOpacity: Double = 0.30  // Only for terminal viewport
    @State private var blurRadius: Double = 50.0
    @State private var backgroundColor: Color = .black
    @State private var showColorPicker: Bool = false
    
    var body: some View {
        ZStack {
            // Transparent base - allows desktop to show through
            Color.clear
                .ignoresSafeArea()
            
            // Window accessor
            WindowAccessor(window: $window)
                .frame(width: 0, height: 0)
            
            // Terminal UI with selective opacity
            VStack(spacing: 0) {
                // Header - OPAQUE solid background
                HStack {
                    Text("Terminal - Custom Blur API")
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    HStack(spacing: 6) {
                        Circle().fill(.red).frame(width: 12, height: 12)
                        Circle().fill(.yellow).frame(width: 12, height: 12)
                        Circle().fill(.green).frame(width: 12, height: 12)
                    }
                }
                .padding()
                .background(
                    Color(red: 0.2, green: 0.2, blue: 0.25)  // Solid opaque color
                )
                
                // Terminal viewport - TRANSPARENT WITH BLUR
                ZStack {
                    // Semi-transparent colored layer for glass effect
                    backgroundColor.opacity(terminalOpacity)
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 6) {
                            terminalOutput("Last login: Sun Oct 19 14:23:45 on ttys001", color: .gray)
                            terminalPrompt()
                            
                            ForEach(0..<15) { i in
                                Group {
                                    terminalPrompt()
                                    terminalOutput("echo 'Testing blur radius: \(i * 5)'", color: .white)
                                    terminalOutput("Testing blur radius: \(i * 5)", color: .cyan)
                                }
                            }
                            
                            terminalPrompt(showCursor: true)
                        }
                        .padding()
                    }
                }
                .border(Color.cyan.opacity(0.3), width: 1)
                
                // Controls Panel - OPAQUE, no blur
                VStack(alignment: .leading, spacing: 20) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundColor(.yellow)
                        Text("Window Effects")
                            .font(.system(.headline, design: .monospaced))
                            .foregroundColor(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 15) {
                        // Terminal Viewport Opacity Control
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Transparency:")
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundColor(.primary)
                                    .frame(width: 140, alignment: .leading)
                                
                                Text(String(format: "%.0f%%", (1.0 - terminalOpacity) * 100))
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundColor(.green)
                                    .frame(width: 50, alignment: .trailing)
                            }
                            
                            Slider(value: $terminalOpacity, in: 0.0...1.0)
                        }
                        
                        // Blur Radius Control
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Blur Radius:")
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundColor(.primary)
                                    .frame(width: 140, alignment: .leading)
                                
                                Text(String(format: "%.0f px", blurRadius))
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundColor(.green)
                                    .frame(width: 50, alignment: .trailing)
                            }
                            
                            Slider(value: $blurRadius, in: 0...100)
                                .onChange(of: blurRadius) { _, newValue in
                                    blurManager.setBlur(for: window, radius: Int(newValue))
                                }
                        }
                        
                        // Background Color Control
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Glass Tint:")
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundColor(.primary)
                                    .frame(width: 140, alignment: .leading)
                                
                                Spacer()
                                
                                ColorPicker("", selection: $backgroundColor, supportsOpacity: false)
                                    .labelsHidden()
                                    .frame(width: 50)
                            }
                            
                            // Preset colors
                            HStack(spacing: 8) {
                                Text("Presets:")
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundColor(.secondary)
                                
                                ForEach([
                                    ("Black", Color.black),
                                    ("White", Color.white),
                                    ("Red", Color(red: 0.8, green: 0.2, blue: 0.2)),
                                    ("Green", Color(red: 0.2, green: 0.8, blue: 0.2)),
                                    ("Blue", Color(red: 0.2, green: 0.4, blue: 0.9)),
                                    ("Purple", Color(red: 0.6, green: 0.2, blue: 0.8))
                                ], id: \.0) { name, color in
                                    Button(action: { backgroundColor = color }) {
                                        Circle()
                                            .fill(color)
                                            .frame(width: 20, height: 20)
                                            .overlay(
                                                Circle()
                                                    .stroke(backgroundColor == color ? Color.cyan : Color.clear, lineWidth: 2)
                                            )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    
                    Divider()
                        .background(Color.white.opacity(0.3))
                    
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Image(systemName: "info.circle.fill")
                                .foregroundColor(.cyan)
                                .font(.system(size: 12))
                            Text("Architecture Note:")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(.cyan)
                        }
                        
                        Group {
                            infoText("• Transparency: 0% = fully opaque, 100% = fully transparent")
                            infoText("• Blur radius: adjusts desktop blur intensity")
                            infoText("• Glass tint: adds color overlay effect")
                            infoText("• White tint = frosted glass, Colors = stained glass")
                        }
                        
                        Text("⚠️ Private API - May break in future macOS versions")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                            .foregroundColor(.red)
                            .padding(.top, 6)
                    }
                }
                .padding()
                .background(
                    Color(red: 0.15, green: 0.15, blue: 0.2)  // Solid opaque color
                )
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                guard let window = window else { return }
                // Keep window FULLY OPAQUE - don't set alphaValue!
                blurManager.setBlur(for: window, radius: Int(blurRadius))
            }
        }
    }
    
    private func terminalPrompt(showCursor: Bool = false) -> some View {
        HStack(spacing: 6) {
            Text("~")
                .foregroundColor(.cyan)
            Text("❯")
                .foregroundColor(.green)
            if showCursor {
                Rectangle()
                    .fill(Color.green)
                    .frame(width: 10, height: 18)
                    .blinking()
            }
        }
        .font(.system(size: 14, design: .monospaced))
    }
    
    private func terminalOutput(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 14, design: .monospaced))
            .foregroundColor(color)
    }
    
    private func infoText(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 10, design: .monospaced))
            .foregroundColor(.white.opacity(0.8))
    }
}

// MARK: - Cursor Blink Animation
extension View {
    func blinking(duration: Double = 0.8) -> some View {
        modifier(BlinkingModifier(duration: duration))
    }
}

struct BlinkingModifier: ViewModifier {
    let duration: Double
    @State private var isVisible = true
    
    func body(content: Content) -> some View {
        content
            .opacity(isVisible ? 1 : 0)
            .onAppear {
                withAnimation(.easeInOut(duration: duration).repeatForever()) {
                    isVisible.toggle()
                }
            }
    }
}

// MARK: - App Entry Point
@main
struct TerminalPrototypeApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 800, minHeight: 600)
        }
        .windowStyle(.hiddenTitleBar)
    }
}
