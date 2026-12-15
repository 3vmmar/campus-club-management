// Home redirect, "page not found" and the error page.
using CampusClub.Data;
using CampusClub.Infrastructure;
using Microsoft.AspNetCore.Mvc;

namespace CampusClub.Controllers;

public sealed class HomeController(Db db) : AppController(db)
{
    [HttpGet("/"), Guard]
    public IActionResult Index() => Redirect(Me.Type switch
    {
        "Student" => "/student",
        "Advisor" => "/advisor",
        _ => "/admin",
    });

    [Route("{**path}", Order = int.MaxValue)]
    public IActionResult NotFoundPage() => ErrorPage(404, "Page not found", "The page you asked for does not exist.");

    [Route("/error/500")]
    public IActionResult ServerError() => ErrorPage(500, "Something went wrong", "The request could not be completed. Please try again.");
}
