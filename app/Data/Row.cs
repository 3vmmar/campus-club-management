// One result row. Columns keep their query order and can be read as
// row["Name"] or, in the Razor pages, as row.Name (missing columns read as null).
using System.Dynamic;

namespace CampusClub.Data;

public sealed class Row : DynamicObject
{
    private readonly List<string> _keys = [];
    private readonly Dictionary<string, object?> _values = new(StringComparer.Ordinal);

    public object? this[string key]
    {
        get => _values.TryGetValue(key, out var v) ? v : null;
        set => Set(key, value);
    }

    public void Set(string key, object? value)
    {
        if (!_values.ContainsKey(key)) _keys.Add(key);
        _values[key] = value;
    }

    public bool Has(string key) => _values.ContainsKey(key);

    public IEnumerable<KeyValuePair<string, object?>> Entries => _keys.Select(k => new KeyValuePair<string, object?>(k, _values[k]));

    public long Long(string key) => Convert.ToInt64(this[key] ?? 0L, System.Globalization.CultureInfo.InvariantCulture);

    public string? Str(string key) => this[key]?.ToString();

    public override bool TryGetMember(GetMemberBinder binder, out object? result)
    {
        result = this[binder.Name];
        return true;
    }

    public override bool TrySetMember(SetMemberBinder binder, object? value)
    {
        Set(binder.Name, value);
        return true;
    }

    public override IEnumerable<string> GetDynamicMemberNames() => _keys;

    public static Row From(IEnumerable<KeyValuePair<string, string>> values)
    {
        var row = new Row();
        foreach (var (k, v) in values) row.Set(k, v);
        return row;
    }
}
