// Campus Club & Event Management System - web application entry point.
using System.Globalization;
using System.Text.Encodings.Web;
using System.Text.Unicode;
using CampusClub.Data;
using CampusClub.Infrastructure;
using CampusClub.Tools;
using Microsoft.Extensions.WebEncoders;

CultureInfo.DefaultThreadCurrentCulture = CultureInfo.InvariantCulture;
CultureInfo.DefaultThreadCurrentUICulture = CultureInfo.InvariantCulture;
EnvFile.Load();

// "dotnet run -- export-queries" writes every SQL statement to database/mysql/03_application_queries.sql
if (args.Contains("export-queries")) { QueryExport.Run(); return; }
// "dotnet run -- generate-sample-data [folder]" writes database/{mysql,sqlserver}/02_sample_data.sql
if (args.Length > 0 && args[0] == "generate-sample-data") { SampleData.Run(args.Length > 1 ? args[1] : null); return; }

var builder = WebApplication.CreateBuilder(new WebApplicationOptions
{
    Args = args,
    ContentRootPath = AppContext.BaseDirectory,
});
var port = int.TryParse(Environment.GetEnvironmentVariable("PORT"), out var p) ? p : 3000;
builder.WebHost.UseUrls($"http://localhost:{port}");
builder.WebHost.ConfigureKestrel(k =>
{
    k.AddServerHeader = false;
    k.Limits.MaxRequestBodySize = 100 * 1024;
});
builder.Logging.AddFilter("Microsoft", LogLevel.Warning);

builder.Services.AddControllersWithViews();
// write non-English characters (·, –, ★, Arabic names) as they are instead of &#x..; codes
builder.Services.Configure<WebEncoderOptions>(o => o.TextEncoderSettings = new TextEncoderSettings(UnicodeRanges.All));
builder.Services.AddSingleton(new Db(Db.ConnectionStringFromEnvironment()));
builder.Services.AddSingleton(new SessionStore(Environment.GetEnvironmentVariable("SESSION_SECRET")));

var app = builder.Build();

app.UseExceptionHandler("/error/500");
app.UseStaticFiles();

// session, then the values available in every page
app.Use(async (ctx, next) =>
{
    var store = ctx.RequestServices.GetRequiredService<SessionStore>();
    ctx.SetSession(store.Load(ctx));
    ctx.Response.OnStarting(() => { store.Save(ctx, ctx.Session()); return Task.CompletedTask; });

    var s = ctx.Session();
    var locals = new PageLocals
    {
        Me = s.User,
        Flash = s.Flash,
        Form = s.FormData != null ? Row.From(s.FormData) : new Row(),
        Path = ctx.Request.Path.Value ?? "/",
        LeaderClubs = s.User?.Type == "Student"
            ? await ctx.RequestServices.GetRequiredService<Db>().Q("leaderClubs", s.User.Id)
            : [],
    };
    s.Flash = [];
    s.FormData = null;
    ctx.Items[nameof(PageLocals)] = locals;
    await next();
});

// routing after the static files, so /style.css never reaches the "page not found" route
app.UseRouting();
app.MapControllers();

// remove sessions that expired
var sweep = new Timer(_ => app.Services.GetRequiredService<SessionStore>().Sweep(), null, TimeSpan.FromMinutes(15), TimeSpan.FromMinutes(15));

app.Lifetime.ApplicationStarted.Register(() => Console.WriteLine($"Campus Club app running at http://localhost:{port}"));
app.Run();
GC.KeepAlive(sweep);
