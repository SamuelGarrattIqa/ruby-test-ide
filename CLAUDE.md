This project is to create a Ruby IDE. Ideally it could be served in a web browser, perhaps with an API or websockets that the browser talks to get context information. Perhaps though if this could a visual studio code extension, that could also work.

# Goal

User can create files in an IDE and edit files and see:
* auto-completes of all methods available and how many parameters
* any ruby docs or yard docs when the method is hovered over
* syntax highlighting on any errors

Experience should at least be as good as `irb` that as you type on a variable it will be give you the list of available methods as it knows the class of the object.

E.g

```
t = 'test' # IDE should work out through reflection this is a class of type `String`
t.st    # User types 'st' on `t` variable
```

Autocomplete results show:

```
t.start_with?                     
t.strip                           
t.strip!
```

# Method

Using the reflexive nature of Ruby, interrograte ruby code to understand the methods available and the `Class` of every ruby object inside it. 

Perhaps Ruby could be run in parallel for the actual code and interogated for each line. Backup could be stored as to information found out and any more information automatically updated when files are changed.

For items that make asyncronous calls like APIs code could not actually be exectuted though perhaps it could make use of unit tests and mocks to get return types.

# Context

Other ruby gems like sorbet aim to give static type checking to Ruby but require extra files that document the methods and return types of classes.

