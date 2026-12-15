// Allowed values (they match the CHECK constraints of the database).
namespace CampusClub.Infrastructure;

public static class C
{
    public static readonly string[] ClubCategories = ["Academic", "Technical", "Cultural", "Sports", "Arts", "Social", "Volunteering", "Other"];
    public static readonly string[] EventCategories = ["Workshop", "Talk", "Competition", "Social", "Trip", "Meeting", "Other"];
    public static readonly string[] BoardRoles = ["Member", "President", "VicePresident", "Treasurer", "Secretary"];
    public static readonly string[] VenueTypes = ["Hall", "Lab", "Auditorium", "Classroom", "Outdoor", "Other"];
    public static readonly string[] ExpenseCategories = ["Catering", "Printing", "Equipment", "Transport", "Prizes", "Marketing", "Other"];
    public static readonly string[] NoteTypes = ["Note", "Remark", "Warning"];

    public static readonly IReadOnlyList<KeyValuePair<string, string>> AdminAudiences =
    [
        new("Everyone", "Everyone (students and staff)"),
        new("AllStudents", "All students"),
        new("AllClubLeaders", "All club leaders"),
    ];

    public static string? AdminAudienceLabel(object? key) => AdminAudiences.FirstOrDefault(a => a.Key == key?.ToString()).Value;

    public static readonly string[] Majors =
    [
        "Computer Science & AI", "Biomedical Sciences", "Nanotechnology", "Physics of Universe",
        "Renewable Energy Engineering", "Aerospace Engineering", "Communications & Information Eng.", "Business Analytics",
    ];

    public static readonly string[] Facilities =
    [
        "Projector", "Sound System", "Whiteboard", "Air Conditioning", "Computers", "Stage Lighting", "Wi-Fi",
        "Wheelchair Access", "Screen", "Lab Benches", "Floodlights",
    ];
}
