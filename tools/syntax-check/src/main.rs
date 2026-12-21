use std::{env, fs, path::Path};
fn inspect(path: &Path, parser: &mut tree_sitter::Parser) -> usize {
    if path.is_dir() {
        return fs::read_dir(path).unwrap().map(|e| inspect(&e.unwrap().path(), parser)).sum();
    }
    if path.extension().and_then(|s| s.to_str()) != Some("swift") { return 0; }
    let source = fs::read_to_string(path).unwrap();
    let tree = parser.parse(&source, None).unwrap();
    let cursor = tree.walk();
    let mut errors = 0;
    fn visit(node: tree_sitter::Node, source: &str, path: &Path, errors: &mut usize) {
        if node.is_error() || node.is_missing() {
            eprintln!("{}:{:?}: {}", path.display(), node.start_position(),
                node.utf8_text(source.as_bytes()).unwrap_or("").chars().take(120).collect::<String>());
            *errors += 1;
        }
        let mut cursor = node.walk();
        for child in node.children(&mut cursor) { visit(child, source, path, errors); }
    }
    visit(cursor.node(), &source, path, &mut errors);
    println!("{}: {} syntax errors", path.display(), errors);
    errors
}
fn main() {
    let path = env::args().nth(1).expect("Pass the project directory");
    let project = fs::read_to_string(Path::new(&path).join("MusicAlarm.xcodeproj/project.pbxproj")).unwrap();
    use openstep_plist::Plist;
    let body = project.lines().skip(1).collect::<Vec<_>>().join("\n");
    let Plist::Dictionary(root) = Plist::parse(&body).expect("Invalid OpenStep project") else { panic!("Invalid root") };
    let Plist::Dictionary(objects) = &root["objects"] else { panic!("Missing objects") };
    fn check_ref(value: &Plist, objects: &openstep_plist::Dictionary) {
        let Plist::String(id) = value else { panic!("Invalid reference: {value:?}") };
        assert!(objects.contains_key(id.as_str()), "Dangling reference: {id}");
    }
    check_ref(&root["rootObject"], objects);
    for object in objects.values() {
        let Plist::Dictionary(fields) = object else { panic!("Invalid object") };
        for key in ["fileRef", "target", "targetProxy", "containerPortal", "buildConfigurationList",
            "productReference", "mainGroup", "productRefGroup", "rootObject"] {
            if let Some(value) = fields.get(key) { check_ref(value, objects); }
        }
        for key in ["children", "files", "buildPhases", "dependencies", "buildConfigurations", "targets"] {
            if let Some(Plist::Array(values)) = fields.get(key) {
                for value in values { check_ref(value, objects); }
            }
        }
    }
    println!("Xcode project OpenStep syntax parsed successfully");
    let mut parser = tree_sitter::Parser::new();
    parser.set_language(&tree_sitter_swift::LANGUAGE.into()).unwrap();
    if inspect(Path::new(&path), &mut parser) != 0 { std::process::exit(1); }
}
