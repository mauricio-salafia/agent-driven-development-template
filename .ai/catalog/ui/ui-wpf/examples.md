# WPF views and view models – examples

**Do: generated properties and an async, cancellable command** (CommunityToolkit.Mvvm 8.4.1+, C# 14).

```csharp
public partial class OrdersViewModel(IOrderService orders) : ObservableObject
{
    [ObservableProperty]
    [NotifyCanExecuteChangedFor(nameof(SearchCommand))]
    public partial string? Query { get; set; }

    public ObservableCollection<OrderRow> Results { get; } = [];

    [RelayCommand(CanExecute = nameof(CanSearch), IncludeCancelCommand = true)]
    private async Task SearchAsync(CancellationToken ct)
    {
        var rows = await orders.SearchAsync(Query!, ct);
        Results.Clear();
        foreach (var row in rows) Results.Add(row);
    }

    private bool CanSearch() => !string.IsNullOrWhiteSpace(Query);
}
```

**Do: bind, keep the list virtualized, name icon-only controls.**

```xml
<DockPanel d:DataContext="{d:DesignInstance Type=vm:OrdersViewModel}">
  <StackPanel DockPanel.Dock="Top" Orientation="Horizontal">
    <TextBox Text="{Binding Query, UpdateSourceTrigger=PropertyChanged}"
             AutomationProperties.Name="Search orders" />
    <Button Command="{Binding SearchCommand}" Content="&#xE721;"
            FontFamily="Segoe MDL2 Assets" AutomationProperties.Name="Search" />
    <Button Command="{Binding SearchCancelCommand}" Content="Cancel" />
  </StackPanel>
  <ListView ItemsSource="{Binding Results}"
            VirtualizingPanel.VirtualizationMode="Recycling" />
</DockPanel>
```

**Don't:** `var rows = orders.SearchAsync(q).Result;` in a click handler, `MessageBox.Show` in a view model, or a `ListView` inside a `ScrollViewer` (virtualization is lost).
