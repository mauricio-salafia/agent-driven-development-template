---
name: ui-maui
title: .NET MAUI pages and view models
area: ui
version: 1.0.0
target: instructions
applyTo: "**/*.xaml,**/*.xaml.cs"
description: "MVVM, compiled binding, navigation, threading, platform code and accessibility rules for .NET MAUI apps. Use when writing or reviewing MAUI XAML pages, code-behind or view models."
requires: [csharp-conventions]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["<UseMaui>true</UseMaui>", "Microsoft.Maui.Controls", "MauiProgram.cs", "AppShell.xaml"]
---

# .NET MAUI pages and view models

How MAUI pages, view models, navigation and platform code are written. Generic C# rules are in `csharp-conventions`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `mvvm_framework` | Which MVVM library? | communitytoolkit-mvvm / none | communitytoolkit-mvvm (source generators, trim-safe) |
| `navigation` | How do pages navigate? | shell / navigation-page | shell (URI routes, flyout and tabs built in) |

## Rules

- Pages bind to view models. View models use no `Microsoft.Maui.Controls` types; navigation, alerts and permissions go through injected services.
- Register pages, view models and services in `MauiProgram.CreateMauiApp`; inject them through constructors.
- Use compiled bindings: set `x:DataType` on every page and every `DataTemplate`. In code use `SetBinding(Label.TextProperty, static (ItemViewModel vm) => vm.Name)` (.NET 9+).
- (mvvm_framework=communitytoolkit-mvvm) View models are `partial` classes deriving from `ObservableObject`, with `[ObservableProperty]` and `[RelayCommand]`. Send messages with `WeakReferenceMessenger`, not `MessagingCenter` (internal in .NET 10).
- (mvvm_framework=none) Implement `INotifyPropertyChanged` once in a base class; expose `Command`/`Command<T>` properties.
- (navigation=shell) Register detail routes with `Routing.RegisterRoute` and navigate with `Shell.Current.GoToAsync` inside a navigation service. Receive data with `IQueryAttributable`; `[QueryProperty]` is not trim-safe. Pass objects with `ShellNavigationQueryParameters`.
- (navigation=navigation-page) Navigate with `Navigation.PushAsync`/`PopAsync` inside a navigation service; resolve pages from the container.
- Never block the UI thread with `.Result`, `.Wait()` or synchronous I/O. From background threads update bound state with `MainThread.BeginInvokeOnMainThread` or `MainThread.InvokeOnMainThreadAsync`.
- Use `CollectionView` for lists; `ListView`, `TableView` and cells are deprecated in .NET 10. Never put a `CollectionView` in a `StackLayout`, `VerticalStackLayout` or `ScrollView`; use a `Grid` row.
- Put platform code in partial classes under `Platforms/<platform>`; use `#if ANDROID` and similar only for one-line differences. Customise controls with handler mappers (`AppendToMapping`).
- Request runtime permissions with `Permissions.CheckStatusAsync<T>()` then `RequestAsync<T>()` on the main thread; handle `Denied`; declare the permission and usage text in the platform manifest.
- Add images as `MauiImage` items in `Resources/Images`: lowercase names of letters, digits and underscores; reference SVGs as `.png`; set `BaseSize` to the display size.
- Give images and icon-only buttons `SemanticProperties.Description`, add `SemanticProperties.Hint` where the action is not obvious, mark headings with `SemanticProperties.HeadingLevel`. Do not set `Description` on a `Label`. Announce status with `SemanticScreenReader.Announce` (see `accessibility`).
- Put styles in `Resources/Styles` dictionaries merged in `App.xaml`; use `AppThemeBinding` for light and dark values.
- Use `DisplayAlertAsync` (.NET 10+) and replace every API that raises an obsolete warning.
- Unsubscribe from long-lived events in `OnDisappearing` or `OnNavigatedFrom`.

## Review checklist

- [ ] Every page and `DataTemplate` has `x:DataType`.
- [ ] View models use no MAUI control types.
- [ ] Navigation data arrives through `IQueryAttributable`.
- [ ] Lists use `CollectionView` outside stack layouts and scroll views.
- [ ] No `.Result`/`.Wait()`; background updates use `MainThread`.
- [ ] Images and icon-only buttons have `SemanticProperties.Description`.

## Verification

- Project sets `<MauiStrictXamlCompilation>true</MauiStrictXamlCompilation>` and `<WarningsAsErrors>$(WarningsAsErrors);XC0022;XC0023;XC0025</WarningsAsErrors>`.
- View-model unit tests in a plain .NET test project (see `xunit`, `nunit` or `mstest`).
- Manual TalkBack and VoiceOver pass on changed pages (optional).
