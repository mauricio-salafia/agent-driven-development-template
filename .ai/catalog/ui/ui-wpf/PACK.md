---
name: ui-wpf
title: WPF views and view models
area: ui
version: 1.0.0
target: instructions
applyTo: "**/*.xaml,**/*.xaml.cs"
description: "MVVM, binding, threading, virtualization and accessibility rules for WPF desktop apps on .NET. Use when writing or reviewing WPF XAML, code-behind or view models."
requires: [csharp-conventions]
conflicts: []
stages: [tech-spec, plan, implement, code-review, tests]
detect: ["<UseWPF>true</UseWPF>", "PresentationFramework", "System.Windows.Controls", "App.xaml"]
---

# WPF views and view models

How WPF views, view models and bindings are written. Generic C# rules are in `csharp-conventions`.

## Setup questions

| Key | Question | Options | Default |
|-----|----------|---------|---------|
| `mvvm_framework` | Which MVVM library? | communitytoolkit-mvvm / prism (Prism 9+ commercial licence above USD 1M revenue) / reactiveui / none | communitytoolkit-mvvm (source generators, no runtime reflection) |
| `di` | Are views and view models resolved from a DI container? | generic-host / none | generic-host (testable view models, one composition root) |

## Rules

- Views bind to view models. View models reference no WPF types (controls, `Window`, `MessageBox`, `Dispatcher`); dialogs and navigation go through service interfaces.
- Code-behind holds view concerns only (focus, animation, visual state); no business logic, data access or service calls.
- Declare `d:DataContext="{d:DesignInstance Type=vm:<Name>ViewModel}"` in each view for design-time binding checks.
- Set `Mode` and `UpdateSourceTrigger` explicitly when the default does not fit (`TextBox.Text` updates on `LostFocus`).
- Validate input with `INotifyDataErrorInfo`; do not throw from property setters.
- (mvvm_framework=communitytoolkit-mvvm) View models are `partial` classes deriving from `ObservableObject` (or `ObservableValidator`). Use `[ObservableProperty]`, `[NotifyPropertyChangedFor]`, `[NotifyCanExecuteChangedFor]` and `[RelayCommand]`; send cross-view-model messages with `WeakReferenceMessenger`.
- (mvvm_framework=prism) View models derive from `BindableBase` and use `SetProperty`; commands are `DelegateCommand` or `AsyncDelegateCommand` (Prism 9+); cross-module messages use `IEventAggregator`.
- (mvvm_framework=reactiveui) View models derive from `ReactiveObject`; commands use `ReactiveCommand.CreateFromTask`; views put subscriptions inside `WhenActivated` with `DisposeWith`.
- (mvvm_framework=none) Implement `INotifyPropertyChanged` once in a base class using `[CallerMemberName]`.
- Commands that do I/O are async and take a `CancellationToken`; disable the trigger while they run. Use `async void` only for event handlers, with a `try`/`catch`.
- Never block the UI thread: no `.Result`, `.Wait()`, `Thread.Sleep` or synchronous I/O. Use `Task.Run` only for CPU-bound work.
- Update bound properties and collections on the UI thread; from background threads use `Dispatcher.InvokeAsync`.
- Keep UI virtualization on for item lists: bind `ItemsSource`, set `VirtualizingPanel.VirtualizationMode="Recycling"`, never set `ScrollViewer.CanContentScroll="False"` or place the list in a `StackPanel` or `ScrollViewer`.
- Give every control without visible text an `AutomationProperties.Name`; link labels with `Label.Target` and access keys (`_Name`); for status text set `AutomationProperties.LiveSetting` and raise `AutomationEvents.LiveRegionChanged` on change (see `accessibility`).
- Put styles, templates, brushes and converters in `ResourceDictionary` files merged in `App.xaml`. Use `StaticResource`; use `DynamicResource` only for values that change at runtime, such as themes.
- Remove handlers from longer-lived objects on `Unloaded`, or use `WeakEventManager<TSource, TEventArgs>`.
- (di=generic-host) Register views, view models and services in the `Microsoft.Extensions.Hosting` host; inject dependencies through constructors, never a service locator.

## Review checklist

- [ ] View models use no WPF types; code-behind holds view logic only.
- [ ] I/O commands are async; no `.Result`, `.Wait()` or unguarded `async void`.
- [ ] Off-thread updates go through the `Dispatcher`.
- [ ] Item lists keep virtualization on.
- [ ] Controls without visible text set `AutomationProperties.Name`.
- [ ] Event subscriptions to longer-lived objects are removed or weak.

## Verification

- View-model unit tests that run without a UI thread (see `xunit`, `nunit` or `mstest`).
- Zero entries in the Visual Studio XAML Binding Failures window for changed views.
- Accessibility Insights for Windows FastPass on changed windows (optional).
