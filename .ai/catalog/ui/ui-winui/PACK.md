---
name: ui-winui
title: WinUI 3 views and view models
area: ui
version: 1.0.0
target: instructions
applyTo: "**/*.xaml,**/*.xaml.cs"
description: "x:Bind, MVVM, threading, virtualization, theming and accessibility rules for WinUI 3 desktop apps on the Windows App SDK. Use when writing or reviewing WinUI XAML, code-behind or view models."
requires: [csharp-conventions]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["Microsoft.WindowsAppSDK", "<UseWinUI>true</UseWinUI>", "Microsoft.UI.Xaml", "Package.appxmanifest"]
---

# WinUI 3 views and view models

How WinUI 3 pages, controls and view models are written. Generic C# rules are in `csharp-conventions`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `mvvm_framework` | Which MVVM library? | communitytoolkit-mvvm / none | communitytoolkit-mvvm (source generators, AOT-ready) |
| `native_aot` | Publish with Native AOT? | yes / no | no (enable after AOT warnings are fixed; Windows App SDK 1.6+) |

## Rules

- Use `Microsoft.UI.Xaml` and `Microsoft.UI.Dispatching` APIs, never the UWP `Windows.UI.Xaml` or `CoreDispatcher` ones.
- Bind with `x:Bind`, not `{Binding}`. `x:Bind` defaults to `OneTime`: set `Mode=OneWay` for changing values and `Mode=TwoWay` for inputs.
- Expose a typed `ViewModel` property in code-behind and bind to it (`{x:Bind ViewModel.Title, Mode=OneWay}`); set `x:DataType` on every `DataTemplate`.
- View models use no `Microsoft.UI.Xaml` types; dialogs, pickers and navigation go through services. Set `XamlRoot` on every `ContentDialog` before `ShowAsync`.
- Code-behind holds view concerns only: focus, animation, visual states.
- (mvvm_framework=communitytoolkit-mvvm) View models are `partial` classes deriving from `ObservableObject`. Put `[ObservableProperty]` on partial properties, not fields (fields are not AOT-compatible in WinRT, MVVMTK0045); use `[RelayCommand]` and `WeakReferenceMessenger`.
- (mvvm_framework=none) Implement `INotifyPropertyChanged` once in a base class using `[CallerMemberName]`.
- Never block the UI thread with `.Result`, `.Wait()` or synchronous I/O. Make I/O commands async with a `CancellationToken`.
- From background threads update bound state through `DispatcherQueue.TryEnqueue`, using the queue captured on the UI thread.
- Show collections with `ListView`, `GridView` or `ItemsView`, which virtualize. Wrap an `ItemsRepeater` in a `ScrollViewer`. Never put a list inside a `StackPanel` or an extra `ScrollViewer`.
- Defer rarely shown elements with `x:Load="False"`; use `x:Phase` in heavy item templates.
- Take colors and brushes from `{ThemeResource}` and define custom ones in `ThemeDictionaries` with `Light`, `Dark` and `HighContrast` keys. No hard-coded colors.
- Give every control without visible text an `AutomationProperties.Name`; mark headings with `AutomationProperties.HeadingLevel`; keep focus visuals (see `accessibility`).
- Put user-visible strings in `.resw` files and reference them with `x:Uid` (see `localization`).
- Remove handlers from longer-lived objects in `Unloaded`.
- (native_aot=yes) Set `<PublishAot>true</PublishAot>`. Types bound with `{Binding}` must be `partial` and carry `[WinRT.GeneratedBindableCustomProperty]`. Treat trim and AOT warnings as errors.

## Review checklist

- [ ] No `{Binding}` where `x:Bind` works; every changing `x:Bind` sets `Mode`.
- [ ] View models use no `Microsoft.UI.Xaml` types.
- [ ] Off-thread updates use `DispatcherQueue.TryEnqueue`.
- [ ] Lists virtualize and are not inside a `StackPanel`.
- [ ] No hard-coded colors; theme resources cover high contrast.
- [ ] Controls without visible text have `AutomationProperties.Name`.

## Verification

- View-model unit tests that run without a UI thread (see `xunit`, `nunit` or `mstest`).
- Manual check of changed views in Light, Dark and a high-contrast theme.
- Accessibility Insights for Windows FastPass on changed windows (optional).
- (native_aot=yes) `dotnet publish` reports no IL2xxx or IL3xxx warnings.
