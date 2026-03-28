# uti-objc

A command line utility for looking up, determining conformance between, and resolving dynamic Uniform Type Identifiers (UTIs) written in Objective C.

This is a rewrite of my existing python tool from my [`mac-utils`](https://github.com/Soliez/mac-utils) repository (Original tool @ [`uti`](https://github.com/Soliez/mac-utils/blob/main/bin/uti)).


#### _Why rewrite an existing Python tool in Objective C?_
> I could lie and claim it was for performance but it was mostly just for fun `¯\_(ツ)_/¯`


## Prerequisites

• macOS with Xcode (or Command Line Tools for Xcode) installed

• Clang toolchain available (`xcode​-select --install` if needed)

## Installation

You can build the tool with either Xcode or the command line.

### **Step 1**:
Clone this repository and `cd` into it.
```bash
git clone https://github.com/Soliez/uti-objc.git && cd uti-objc
```

### **Option 1**: Build with Xcode

1. Open `uti-objc.xcodeproj` in Xcode.
2. Choose Product > Build (⌘B).
3. Move the built executable to `/usr/local/bin`

    ```bash
    sudo mv ~/Library/Developer/Xcode/DerivedData/uti-objc-*/Build/Products/Debug/urlp /usr/local/bin
    ```

### **Option 2**: CLI build

1. Compile `main.m` using `clang`
    ```bash
    xcrun --sdk macosx clang -framework Foundation -framework UniformTypeIdentifiers uti-objc/main.m -o uti-objc/uti
    ```
2. Move the built executable to `/usr/local/bin`

    ```bash
    sudo mv uti-objc/uti /usr/local/bin
    ``` 

## Usage
```
uti [-h] {get, resolve, conforms} <ARGUMENTS>
```

## Examples

### **`uti get`**:
```bash
uti get Image.png
```
#### **Output**:
```plain-text
public.png
```

### **`uti resolve`**:
```bash
uti resolve 'dyn.ah62d4r34gq81k3p2su1zuppgsm10esvvhzxhe55c'
```
#### **Output**:
```plain-text
?UTTypeConformsTo=public.text:public.mime-type=text/X-frob:public.filename-extension=frob
```

### **`uti conforms`**:
```bash
uti conforms public.png public.image
```
#### **Output**:
```
true
```

_Alternatively, you can supply a filepath to either or both child and parent UTI arguments_

```bash
uti conforms ~/Pictures/Image.png public.image
```

#### **Output**:
```bash
true
```