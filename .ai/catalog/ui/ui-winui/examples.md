# WinUI 3 views and view models – examples

**Do: a typed `ViewModel` property and explicit `x:Bind` modes.**

```csharp
public sealed partial class OrdersPage : Page
{
    public OrdersViewModel ViewModel { get; } = Ioc.Default.GetRequiredService<OrdersViewModel>();
    public OrdersPage() => InitializeComponent();
}
```

```xml
<Grid Background="{ThemeResource ApplicationPageBackgroundThemeBrush}">
  <Grid.RowDefinitions><RowDefinition Height="Auto" /><RowDefinition /></Grid.RowDefinitions>
  <StackPanel Orientation="Horizontal" Spacing="8">
    <TextBox Text="{x:Bind ViewModel.Query, Mode=TwoWay, UpdateSourceTrigger=PropertyChanged}"
             AutomationProperties.Name="Search orders" />
    <Button Command="{x:Bind ViewModel.SearchCommand}" AutomationProperties.Name="Search">
      <SymbolIcon Symbol="Find" />
    </Button>
  </StackPanel>
  <ListView Grid.Row="1" ItemsSource="{x:Bind ViewModel.Results, Mode=OneWay}">
    <ListView.ItemTemplate>
      <DataTemplate x:DataType="models:OrderRow">
        <TextBlock Text="{x:Bind Customer}" />
      </DataTemplate>
    </ListView.ItemTemplate>
  </ListView>
</Grid>
```

**Do: return to the UI thread through the captured `DispatcherQueue`.**

```csharp
private readonly DispatcherQueue dispatcher = DispatcherQueue.GetForCurrentThread();

private void OnPriceTick(object? sender, PriceEventArgs e) =>
    dispatcher.TryEnqueue(() => Price = e.Value);
```

**Don't:** `Text="{x:Bind ViewModel.Status}"` for a value that changes (it never updates), `Foreground="#FF0000"`, `ShowAsync()` on a `ContentDialog` without `XamlRoot`, or a `ListView` inside a `ScrollViewer`.
