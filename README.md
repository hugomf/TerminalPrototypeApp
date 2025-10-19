# Terminal Prototype Application

A macOS SwiftUI application that demonstrates advanced window transparency and blur effects using private CoreGraphics APIs, similar to popular terminal applications like iTerm2 and WezTerm.

## 🎯 Purpose

This project was created as a **learning exercise** to understand how private CoreGraphics APIs work for window blur effects. The goal is to **mimic these same visual effects in a Rust application using GTK4.1**, where such private APIs are not available. By understanding the CoreGraphics implementation, I can recreate similar visual effects using cross-platform GTK drawing and compositing techniques.

## ✨ Features

- **Custom Window Blur Effects**: Uses private CoreGraphics APIs to create beautiful backdrop blur effects
- **Glass-like Transparency**: Terminal viewport with adjustable transparency levels
- **Dynamic Blur Radius Control**: Real-time adjustment of blur intensity (0-100px)
- **Glass Tint Customization**: Multiple color presets and custom color picker for stained glass effects
- **Terminal-like Interface**: Authentic terminal UI with blinking cursor animation
- **Real-time Preview**: All effects are applied instantly as you adjust settings

## 📱 Preview

![TerminalPrototypeApp UI Example](images/UI-example.png)

*Example of the application interface showing the terminal viewport with blur effects, glass tint customization, and control panels.*

## 🏗️ Architecture

### Core Components

- **WindowBlurManager**: Handles private CoreGraphics API integration for window blur effects
- **WindowAccessor**: SwiftUI wrapper for accessing NSWindow properties
- **ContentView**: Main interface with terminal UI and control panels
- **Private API Integration**: Dynamic loading of `CGSSetWindowBackgroundBlurRadius` and connection management

### Technical Implementation

The app uses private CoreGraphics APIs that are not officially documented:

```swift
// Private API function signatures
typealias CGSSetWindowBackgroundBlurRadiusFunc = @convention(c) (CGSConnectionID, CGSWindowID, UInt32) -> Int32

func CGSSetWindowBackgroundBlurRadius(_ connection: CGSConnectionID, _ windowNumber: CGSWindowID, _ radius: UInt32) -> Int32
```

### Architecture Flow

```mermaid
graph TB
    A[ContentView] --> B[WindowBlurManager]
    A --> C[WindowAccessor]
    C --> D[NSWindow Access]

    B --> E[Dynamic Library Loading]
    E --> F[dlopen CoreGraphics]
    F --> G[dlsym Private Functions]

    B --> H[getConnectionID]
    H --> I[CGSDefaultConnectionForThread]
    I --> J[Connection ID]

    B --> K[setBlur]
    K --> L[Window Configuration]
    L --> M[Window Properties]
    M --> N[isOpaque = false]
    M --> O[backgroundColor = clear]
    M --> P[titlebarAppearsTransparent = true]

    K --> Q[CGSSetWindowBackgroundBlurRadius]
    Q --> R[Apply Blur Effect]
    R --> S[Window Redraw]

    A --> T[UI Controls]
    T --> U[Sliders/ColorPicker]
    U --> V[Real-time Updates]
    V --> K
```

## ⚠️ Important Notes

### Private API Usage
This application uses **private CoreGraphics APIs** that are not part of the official macOS SDK:

- `CGSSetWindowBackgroundBlurRadius` - Sets window background blur radius
- `CGSDefaultConnectionForThread` - Gets CoreGraphics connection ID

**Warning**: These APIs may break in future macOS versions without notice.

### Window Transparency Requirements
For blur effects to work properly:
- Window must be **non-opaque** (`isOpaque = false`)
- Background color must be **clear** (`backgroundColor = .clear`)
- Titlebar transparency must be enabled

## 🚀 Requirements

- **macOS**: 12.0 or later (Monterey+ recommended for best blur effects)
- **Xcode**: 14.0 or later
- **Swift**: 5.7 or later

## 🛠️ Setup & Installation

1. **Clone or download** the project files
2. **Open** `TerminalPrototypeApp.xcodeproj` in Xcode
3. **Build and run** the application (⌘ + R)

### Development Setup

```bash
# If using Swift Package Manager (not required for this project)
swift build

# Run in Xcode
open TerminalPrototypeApp.xcodeproj
```

## 🎮 Usage

1. **Launch** the application - the window will appear with blur effects applied
2. **Adjust Transparency**: Use the transparency slider (0% = opaque, 100% = fully transparent)
3. **Control Blur Radius**: Move the blur radius slider to adjust desktop blur intensity
4. **Customize Glass Tint**: Choose from preset colors or use the color picker
5. **View Effects**: Changes are applied in real-time to the terminal viewport

### Control Panel

- **Transparency**: Controls the opacity of the terminal viewport background
- **Blur Radius**: Adjusts the intensity of the desktop blur effect (0-100px)
- **Glass Tint**: Adds color overlay for stained glass effects
  - White = Frosted glass effect
  - Colors = Stained glass effect

## 🎨 Color Presets

The app includes several built-in color presets:

- **Black**: Clear glass effect
- **White**: Frosted glass effect
- **Red**: Warm stained glass
- **Green**: Cool stained glass
- **Blue**: Ocean glass effect
- **Purple**: Amethyst glass effect

## 🔧 Customization

### Adding New Color Presets

To add new color presets, modify the preset array in `ContentView.swift`:

```swift
ForEach([
    ("Custom Color", Color(red: 0.5, green: 0.8, blue: 0.9)),
    // Add your custom colors here
], id: \.0) { name, color in
    // ... existing code
}
```

### Adjusting Default Values

Default values can be modified in the `@State` properties:

```swift
@State private var terminalOpacity: Double = 0.30  // Default: 70% opaque
@State private var blurRadius: Double = 50.0       // Default: 50px blur
@State private var backgroundColor: Color = .black // Default: black tint
```

## 🐛 Troubleshooting

### Blur Effects Not Working

1. **Check Window Settings**: Ensure window is properly configured as non-opaque
2. **macOS Version**: Some blur effects work better on newer macOS versions
3. **Restart Application**: Private APIs may need a fresh application launch

### Performance Issues

- Reduce blur radius for better performance
- Lower transparency values reduce GPU load
- Close other applications to free up system resources

### Build Errors

If you encounter build errors related to private APIs:

1. **Clean Build**: Product → Clean Build Folder (⌘ + Shift + K)
2. **Restart Xcode**: Complete restart of Xcode
3. **Check Target**: Ensure minimum deployment target is set correctly

## 📝 Technical Details

### Private API Functions

The application dynamically loads these private functions:

- `CGSSetWindowBackgroundBlurRadius` - Main blur effect function
- `CGSDefaultConnectionForThread` - Gets graphics connection
- `CGSMainConnectionID` - Alternative connection method
- `_CGSDefaultConnection` - Fallback connection method

### Memory Management

- Uses `dlopen`/`dlsym` for dynamic symbol loading
- Proper handle management to avoid memory leaks
- Automatic cleanup of CoreGraphics resources

### Thread Safety

- All blur operations are performed on the main thread
- Uses `DispatchQueue.main.async` for UI updates
- Proper synchronization for window property changes

## 🤝 Contributing

When contributing to this project:

1. Be aware of private API usage limitations
2. Test on multiple macOS versions
3. Document any new features or changes
4. Consider performance implications of new effects

## 📄 License

This project is provided as-is for educational and demonstration purposes. The use of private APIs may violate macOS application store guidelines.

## 🔗 Related Projects

- [iTerm2](https://iterm2.com/) - Popular terminal emulator with blur effects
- [WezTerm](https://wezfurlong.org/wezterm/) - GPU-accelerated terminal emulator
- [Alacritty](https://alacritty.org/) - Cross-platform terminal emulator

## 📧 Support

For questions or issues related to this prototype application, please check the troubleshooting section above or examine the source code comments for implementation details.

---

**Note**: This application demonstrates advanced macOS window management techniques and is intended for educational purposes. The use of private APIs means this code may break with future macOS updates.
