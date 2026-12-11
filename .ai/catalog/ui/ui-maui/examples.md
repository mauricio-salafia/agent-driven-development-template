# .NET MAUI pages and view models – examples

**Do: compiled bindings on the page and the item template.**

```xml
<ContentPage xmlns="http://schemas.microsoft.com/dotnet/2021/maui"
             xmlns:x="http://schemas.microsoft.com/winfx/2009/xaml"
             xmlns:vm="clr-namespace:Shop.ViewModels"
             x:Class="Shop.Views.OrdersPage"
             x:DataType="vm:OrdersViewModel">
  <Grid RowDefinitions="Auto,*">
    <Label Text="Orders" SemanticProperties.HeadingLevel="Level1" />
    <CollectionView Grid.Row="1" ItemsSource="{Binding Orders}">
      <CollectionView.ItemTemplate>
        <DataTemplate x:DataType="vm:OrderItem">
          <Label Text="{Binding Customer}" />
        </DataTemplate>
      </CollectionView.ItemTemplate>
    </CollectionView>
  </Grid>
</ContentPage>
```

**Do: receive Shell navigation data with `IQueryAttributable`.**

```csharp
public partial class OrderDetailViewModel : ObservableObject, IQueryAttributable
{
    [ObservableProperty]
    public partial Order? Order { get; set; }

    public void ApplyQueryAttributes(IDictionary<string, object> query)
    {
        if (query.TryGetValue("order", out var value) && value is Order order)
            Order = order;
    }
}
// await Shell.Current.GoToAsync("orderdetail",
//     new ShellNavigationQueryParameters { ["order"] = selected });
```

**Don't:** `<ListView>` in new pages, a `CollectionView` inside a `VerticalStackLayout`, `[QueryProperty]` in trimmed or NativeAOT apps, or `Task.Delay(500).Wait()` on the UI thread.
