// Allowed values (they match the CHECK constraints of the database).
module.exports = {
  clubCategories: ['Academic', 'Technical', 'Cultural', 'Sports', 'Arts', 'Social', 'Volunteering', 'Other'],
  eventCategories: ['Workshop', 'Talk', 'Competition', 'Social', 'Trip', 'Meeting', 'Other'],
  boardRoles: ['Member', 'President', 'VicePresident', 'Treasurer', 'Secretary'],
  venueTypes: ['Hall', 'Lab', 'Auditorium', 'Classroom', 'Outdoor', 'Other'],
  expenseCategories: ['Catering', 'Printing', 'Equipment', 'Transport', 'Prizes', 'Marketing', 'Other'],
  noteTypes: ['Note', 'Remark', 'Warning'],
  adminAudiences: { Everyone: 'Everyone (students and staff)', AllStudents: 'All students', AllClubLeaders: 'All club leaders' },
  majors: ['Computer Science & AI', 'Biomedical Sciences', 'Nanotechnology', 'Physics of Universe',
    'Renewable Energy Engineering', 'Aerospace Engineering', 'Communications & Information Eng.', 'Business Analytics'],
  facilities: ['Projector', 'Sound System', 'Whiteboard', 'Air Conditioning', 'Computers', 'Stage Lighting', 'Wi-Fi',
    'Wheelchair Access', 'Screen', 'Lab Benches', 'Floodlights'],
};
