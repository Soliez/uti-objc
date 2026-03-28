//
//  main.m
//  uti-objc
//
//  Created by Erik Solis  on 2026-03-18.
//

#import <Foundation/Foundation.h>
#import <UniformTypeIdentifiers/UTType.h>


const char *BLACK = "";
const char *RED = "";
const char *GREEN = "";
const char *YELLOW = "";
const char *BLUE = "";
const char *MAGENTA = "";
const char *CYAN = "";
const char *WHITE = "";
const char *RESET = "";


void setTerminalColors(void)
{
    int isTTY = isatty(STDOUT_FILENO);
    int noColor = (getenv("NO_COLOR") != NULL);
    
    if (isTTY && !noColor){
        BLACK = "\033[30;1m";
        RED = "\033[31;1m";
        GREEN = "\033[32;1m";
        YELLOW = "\033[33;1m";
        BLUE = "\033[34;1m";
        MAGENTA = "\033[35;1m";
        CYAN = "\033[36;1m";
        WHITE = "\033[37;1m";
        RESET = "\033[0m";
    }
}


void showUsage(void)
{
    fprintf(stderr,
            "%sUsage%s: %s [%s-h%s] {%sget%s, %sresolve%s, %sconforms%s} ...\n",
            WHITE, RESET,
            getprogname(),
            YELLOW, RESET,
            YELLOW, RESET,
            YELLOW, RESET,
            YELLOW, RESET);
}


void showHelp(void)
{
    fprintf(
        stdout,
        "%sUsage%s: %suti%s [%s-h%s] {%sget%s,%sresolve%s,%sconforms%s} <%sARGUMENTS%s>\n"
        "\n"
        "Uniform Type Identifier (UTI) Utility\n"
        "\n"
        "%spositional arguments%s:\n"
        "  {get,resolve,conforms}\n"
        "                        %sSubcommands%s\n"
        "    %sget%s                 Get the UTI of a file\n"
        "    %sresolve%s             Resolve a dynamic UTI\n"
        "    %sconforms%s            Check UTI conformity\n"
        "\n"
        "%soptions%s:\n"
        "  %s-h%s, %s--help%s            Show this help message and exit\n"
        "\n"
        "%sExamples:%s\n"
        "  uti get MyFile.dat\n"
        "  uti get --show-dynamic MyFile.dat\n"
        "  uti resolve dyn.ah62d4r3qkk7dgtpyqz6hkp42fzxhe55cfvy042phqy1zuppgsm10esvvhzxhe55c\n"
        "  uti conforms public.png public.image\n"
        "  uti conforms MyFile.dat public.data --verbose\n"
        "\n"
        "%sMore Information:%s\n"
        "  See the manual page with 'man uti'\n",
        WHITE, RESET, MAGENTA, RESET, CYAN, RESET, CYAN, RESET, CYAN, RESET, CYAN, RESET, CYAN, RESET,
        WHITE, RESET,
        WHITE, RESET,
        CYAN,  RESET,
        CYAN,  RESET,
        CYAN,  RESET,
        WHITE, RESET,
        CYAN,  RESET, CYAN, RESET,
        WHITE, RESET,
        WHITE, RESET
    );
}


BOOL PathExists(NSString* path)
{
    NSFileManager * manager = [NSFileManager defaultManager];
    return [manager fileExistsAtPath:path];
}


NSString * GetFileUTI(NSString* filePath)
{
    NSURL *url = [NSURL fileURLWithPath:filePath];
    NSString *utiStr = nil;
    NSError *error = nil;
    
    [url getResourceValue:&utiStr forKey:NSURLTypeIdentifierKey error:&error];
    if (!utiStr && error){
        fprintf(stderr, "%sError%s: No value associated with NSURLTypeIdentifierKey for file '%s' : %s", RED, RESET, [filePath UTF8String], [[error localizedDescription] UTF8String]);
    }
    return utiStr;
}


UTType * TypeWithUTI(NSString* uti)
{
    UTType *type = [UTType typeWithIdentifier:uti];
    if (!type){
        fprintf(stderr, "%sError%s: Unable to to instantiate type from UTI string %s\n", RED, RESET, [uti UTF8String]);
    }
    return type;
}


BOOL TypeConforms(UTType* type, UTType* parentType)
{
    return [type conformsToType:parentType];
}


BOOL IsDynamicUTI(NSString *uti)
{
    return [[UTType typeWithIdentifier:uti] isDynamic];
}


static NSString *ResolveUTIArgument(NSString *arg) {
    if (PathExists(arg)) {
        return GetFileUTI(arg);
    }
    return arg;
}


NSString * DecodeDynamicUTI(NSString* uti)
{
    UTType *type = TypeWithUTI(uti);
    
    if (type == nil){
        fprintf(stderr, "%sError%s: Unable to instantiate UTType from UTI '%s'\n", RED, RESET, [uti UTF8String]);
        return nil;
    }
    
    if (![type isDynamic]){
        fprintf(stderr, "%sError%s: Input string '%s' not recognized as a dynamic UTI\n", RED, RESET, [uti UTF8String]);
        return nil;
    }
    
    static int8_t asciiTable[256];
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        for (int i = 0; i < 256; i++) {
            asciiTable[i] = -1;
        }
        const char *vector = "abcdefghkmnpqrstuvwxyz0123456789";
        for (int i = 0; vector[i] != '\0'; i++) {
            asciiTable[(uint8_t)vector[i]] = (int8_t)i;
        }
    });
    
    NSString *encoded = [uti substringFromIndex:[@"dyn.a" length]];
    NSData *asciiData = [encoded dataUsingEncoding:NSASCIIStringEncoding];
    
    if (asciiData == nil){
        fprintf(stderr, "%sError%s: Encoded payload segment of dynamic UTI '%s' contains non-ascii data\n", RED, RESET, [uti UTF8String]);
        return nil;
    }
    
    const uint8_t *bytes = asciiData.bytes;
    NSUInteger length = asciiData.length;
    
    NSMutableData *output = [NSMutableData data];
    uint32 decoded = 0;
    NSUInteger decodedBits = 0;
    
    for (NSUInteger i = 0; i < length; i++) {
        int8_t position = asciiTable[bytes[i]];
        if (position < 0){
            fprintf(stderr, "%sError%s: Character '%hu' invalid for custom encoding scheme", RED, RESET, bytes[i]);
            return nil;
        }
        
        decoded = (decoded << 5) | (uint32_t)position;
        decodedBits += 5;
        
        while (decodedBits >= 8) {
            NSUInteger extra = decodedBits - 8;
            uint8_t byte = (uint8_t)(decoded >> extra);
            [output appendBytes:&byte length:1];
            decoded &= (1U << extra) -1U;
            decodedBits = extra;
        }
    }
    
    if (decoded != 0) {
        fprintf(stderr, "%lu leftover bits: %u\n", (unsigned long)decodedBits, decoded);
        return nil;
    }
    
    NSString *decodedUTI = [[NSString alloc] initWithData:output encoding:NSUTF8StringEncoding];
    
    if (decodedUTI == nil) {
        fprintf(stderr, "%sError%s: Invalid UTF-8 in decode result\n", RED, RESET);
        return nil;
    }
    
    return decodedUTI;
}


static NSDictionary<NSString * , NSString *> *UTIPropertiesMap(void)
{
    static NSDictionary<NSString *, NSString *> *map;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        map = @{
            @"0": @"UTTypeConformsTo",
            @"1": @"public.filename-extension",
            @"2": @"com.apple.ostype",
            @"3": @"public.mime-type",
            @"4": @"com.apple.nspboard-type",
            @"5": @"public.url-scheme",
            @"6": @"public.data",
            @"7": @"public.text",
            @"8": @"public.plain-text",
            @"9": @"public.utf16-plain-text",
            @"A": @"com.apple.traditional-mac-plain-text",
            @"B": @"public.image",
            @"C": @"public.video",
            @"D": @"public.audio",
            @"E": @"public.directory",
            @"F": @"public.folder"
        };
    });
    return map;
}


static NSString *ExpandUTIValue(NSDictionary<NSString *, NSString *> *properties, NSString *expandedKey, NSString *value)
{
    if ([expandedKey isEqualToString:@"public.filename-extension"]) {
        return value;
    }
    
    NSArray<NSString *> *parts = [value componentsSeparatedByString:@","];
    NSMutableArray<NSString *> *output = [NSMutableArray arrayWithCapacity:parts.count];
    
    for (NSString *part in parts){
        [output addObject:(properties[part] ?: part)];
    }
    
    return [output componentsJoinedByString:@","];
}


NSString * UTIStringReplace(NSString* decodedUTI)
{
    if (decodedUTI == nil) {
        return nil;
    }
    
    NSDictionary<NSString *, NSString *> *properties = UTIPropertiesMap();
    NSArray<NSString *> *segments = [decodedUTI componentsSeparatedByString:@":"];
    NSMutableArray<NSString *> *output = [NSMutableArray arrayWithCapacity:segments.count];
    
    for (NSUInteger i = 0; i < segments.count; i++) {
        NSString *segment = segments[i];
        
        NSString *delimeter = nil;
        NSString *body = nil;
        
        if ([segment hasPrefix:@"?"]) {
            delimeter = @"?";
            body = [segment substringFromIndex:1];
        } else {
            delimeter = (i == 0) ? @"" : @":";
            body = segment;
        }
        
        NSRange equalsRange = [body rangeOfString:@"="];
        if (equalsRange.location == NSNotFound || equalsRange.location == 0) {
            [output addObject:[NSString stringWithFormat:@"%@%@", delimeter, body]];
            continue;
        }
        
        NSString *key = [body substringToIndex:equalsRange.location];
        NSString *value = [body substringFromIndex:equalsRange.location + 1];
        
        NSString *expandedKey = properties[key] ?: key;
        NSString *expandedValue = ExpandUTIValue(properties, expandedKey, value);
        
        [output addObject:[NSString stringWithFormat:@"%@%@=%@", delimeter, expandedKey, expandedValue]];
    }
    
    return [output componentsJoinedByString:@""];
}


static int HandleGetCommand(NSArray<NSString *> *args);
static int HandleResolveCommand(NSArray<NSString *> *args);
static int HandleConformsCommand(NSArray<NSString *> *args);
static int RunCLI(int argc, char * argv[])
{
    if (argc < 2) {
        showUsage();
        return 1;
    }
    
    NSString *command = [NSString stringWithUTF8String:argv[1]];
    
    NSMutableArray<NSString *> *args = [NSMutableArray array];
    for (int i = 2; i < argc; i++) {
        [args addObject:[NSString stringWithUTF8String:argv[i]]];
    }
    
    if ([command isEqualToString:@"get"]) {
        return HandleGetCommand(args);
    } else if ([command isEqualToString:@"resolve"]) {
        return HandleResolveCommand(args);
    } else if ([command isEqualToString:@"conforms"]){
        return HandleConformsCommand(args);
    } else if ([command isEqualToString:@"-h"] || [command isEqualToString:@"--help"]){
        showHelp();
        return 0;
    } else {
        fprintf(stderr, "%sError%s: Unknown subcommand '%s'. Choose from 'get', 'resolve', 'conforms'.\n", RED, RESET, argv[1]);
        showUsage();
        return 1;
    }
}


static int HandleGetCommand(NSArray<NSString *> *args)
{
    if (args.count != 1) {
        fprintf(stderr, "%sError%s: 'get' subcommand expects exactly 1 argument (a filepath)\n", RED, RESET);
        return 1;
    }
    
    NSString *path = args[0];
    NSString *uti = GetFileUTI(path);
    
    if (uti == nil) {
        fprintf(stderr, "%sError%s: Failed to determine UTI for '%s'.\n", RED, RESET, [path UTF8String]);
        return 1;
    }
    printf("%s\n", [uti UTF8String]);
    return 0;
}


static int HandleResolveCommand(NSArray<NSString *> *args)
{
    if (args.count != 1) {
        fprintf(stderr, "%sError%s: 'resolve' subcommand expects exactly 1 argument (a dynamic UTI or filepath)\n", RED, RESET);
        return 1;
    }
    
    NSString *input = args[0];
    NSString *uti = nil;
    
    if (PathExists(input)){
        uti = GetFileUTI(input);
        if (uti == nil){
            fprintf(stderr, "%sError%s: Failed to determine UTI for '%s'.\n", RED, RESET, [input UTF8String]);
            return 1;
        }
    } else {
        uti = input;
    }
    
    if (!IsDynamicUTI(uti)) {
        fprintf(stderr, "%sError%s: '%s' is not a dynamic UTI.\n", RED, RESET, [uti UTF8String]);
        return 1;
    }
    
    NSString *decoded = DecodeDynamicUTI(uti);
    if (decoded == nil) {
        fprintf(stderr, "%sError%s: failed to decode dynamic UTI.\n", RED, RESET);
        return 1;
    }
    
    NSString *expanded = UTIStringReplace(decoded);
    if (expanded == nil) {
        fprintf(stderr, "%sError%s: failed to expand decoded dynamic UTI.\n", RED, RESET);
        return 1;
    }
    
    printf("%s\n", [expanded UTF8String]);
    return 0;
}


static int HandleConformsCommand(NSArray<NSString *> *args)
{
    if (args.count < 2) {
        fprintf(stderr, "%sError%s: 'conforms' subcommand expects exactly 2 arguments (a dynamic UTI or filepath)\n", RED, RESET);
        return 1;
    }
    
    NSString *lhs = ResolveUTIArgument(args[0]);
    if (lhs == nil) {
        fprintf(stderr, "%sError%s: Failed to reseolve first argument '%s' to a UTI.\n", RED, RESET, [args[0] UTF8String]);
        return 1;
    }
    
    NSString *rhs = ResolveUTIArgument(args[1]);
    if (rhs == nil) {
        fprintf(stderr, "%sError%s: Failed to reseolve second argument '%s' to a UTI.\n", RED, RESET, [args[1] UTF8String]);
        return 1;
    }
    
    UTType *lhsType = TypeWithUTI(lhs);
    UTType *rhsType = TypeWithUTI(rhs);
    
    if (lhsType == nil) {
        fprintf(stderr, "%sError%s: Invalid UTI for '%s'.\n", RED, RESET, [lhs UTF8String]);
        return 1;
    }
    
    if (rhsType == nil) {
        fprintf(stderr, "%sError%s: Invalid UTI for '%s'.\n", RED, RESET, [rhs UTF8String]);
        return 1;
    }
    
    BOOL conforms = TypeConforms(lhsType, rhsType);
    printf("%s\n", conforms ? "true": "false");
    return conforms ? 0 : 2;
}


int main(int argc, char * argv[])
{
    @autoreleasepool {
        setTerminalColors();
        return RunCLI(argc, argv);
    }
}

