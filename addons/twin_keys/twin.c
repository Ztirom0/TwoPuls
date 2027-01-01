// Windows x64, Godot 4.5. Foreground-only Raw Input for the local two-keyboard mode.
// Only action presses and slide edges from the paired keyboards reach the game.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include "gdextension_interface.h"

static HWND window;
static HANDLE devices[24];
static unsigned held[24], buffer[64], head, tail;
static const wchar_t CLASS[] = L"Doppelpuls.LocalKeyboards";

static LRESULT CALLBACK receive(HWND w, UINT msg, WPARAM wp, LPARAM lp) {
    if (msg == WM_INPUT && GET_RAWINPUT_CODE_WPARAM(wp)==RIM_INPUT) {
        RAWINPUT raw;
        UINT len=sizeof(raw);
        if (GetRawInputData((HRAWINPUT)lp,RID_INPUT,&raw,&len,sizeof(RAWINPUTHEADER))<=sizeof(raw)
            && raw.header.dwType==RIM_TYPEKEYBOARD && raw.header.hDevice) {
            unsigned key=raw.data.keyboard.VKey;
            if(key=='Q'||key=='E'||key==VK_SPACE||key==VK_SHIFT) {
                for(unsigned i=0;i<24;i++) {
                    if(devices[i] && devices[i]!=raw.header.hDevice) continue;
                    devices[i]=raw.header.hDevice;
                    unsigned code=key=='Q'?1:key=='E'?2:key==VK_SPACE?3:4;
                    unsigned mask=1u<<code;
                    if(raw.data.keyboard.Flags & RI_KEY_BREAK) {
                        if(!(held[i]&mask)) break;
                        held[i]&=~mask;
                        if(code!=4) break;
                        code=5;
                    } else {
                        if(held[i]&mask) break;
                        held[i]|=mask;
                    }
                    if(head-tail<64) buffer[head++%64]=((i+1)<<3)|code;
                    break;
                }
            }
        }
    }
    return DefWindowProcW(w,msg,wp,lp);
}

static void stop(void) {
    if(window) {
        RAWINPUTDEVICE d={1,6,RIDEV_REMOVE,NULL};
        RegisterRawInputDevices(&d,1,sizeof(d));
        DestroyWindow(window);
        window=NULL;
        UnregisterClassW(CLASS,GetModuleHandleW(NULL));
    }
    head=tail=0;
    ZeroMemory(held,sizeof(held));
}
static int64_t poll_keys(int close) {
    if(close) {stop();return 0;}
    if(!window) {
        HINSTANCE app=GetModuleHandleW(NULL);
        WNDCLASSW c={0};
        c.hInstance=app; c.lpfnWndProc=receive; c.lpszClassName=CLASS;
        RegisterClassW(&c);
        window=CreateWindowExW(0,CLASS,L"",0,0,0,0,0,HWND_MESSAGE,0,app,NULL);
        RAWINPUTDEVICE d={1,6,0,window};
        if(!window||!RegisterRawInputDevices(&d,1,sizeof(d))) {stop();return -1;}
    }
    return tail<head?buffer[tail++%64]:0;
}
static GDExtensionInterfaceGetProcAddress api;
static GDExtensionClassLibraryPtr library;
static GDExtensionVariantFromTypeConstructorFunc as_int;
static void *class_name, *parent_name, *method_names[2];
static void invoke(void *stop_requested,GDExtensionClassInstancePtr instance,const GDExtensionConstVariantPtr *args,GDExtensionInt n,GDExtensionVariantPtr result,GDExtensionCallError *error) {
    int64_t value=poll_keys(stop_requested!=NULL);
    as_int(result,&value);
    error->error=GDEXTENSION_CALL_OK;
}
static void invoke_ptr(void *s,GDExtensionClassInstancePtr i,const GDExtensionConstTypePtr *a,GDExtensionTypePtr ret) {
    *(int64_t*)ret=poll_keys(s!=NULL);
}
#define FN(type,name) ((GDExtensionInterface##type)api(name))
static void start(void *data,GDExtensionInitializationLevel level) {
    if(level!=GDEXTENSION_INITIALIZATION_SCENE) return;
    GDExtensionInterfaceStringNameNewWithLatin1Chars name=FN(StringNameNewWithLatin1Chars,"string_name_new_with_latin1_chars");
    as_int=FN(GetVariantFromTypeConstructor,"get_variant_from_type_constructor")(GDEXTENSION_VARIANT_TYPE_INT);
    name(&class_name,"TwinKeys",1);name(&parent_name,"Object",1);
    name(&method_names[0],"poll_key",1);name(&method_names[1],"stop_input",1);
    GDExtensionClassCreationInfo4 info={0};
    info.is_abstract=1;info.is_exposed=1;
    FN(ClassdbRegisterExtensionClass4,"classdb_register_extension_class4")(library,&class_name,&parent_name,&info);
    void *empty=NULL;
    GDExtensionPropertyInfo ret={GDEXTENSION_VARIANT_TYPE_INT,&empty,&empty,0,&empty,6};
    for(int j=0;j<2;j++) {
        GDExtensionClassMethodInfo m={0};
        m.name=&method_names[j];m.method_userdata=j?&class_name:NULL;
        m.method_flags=GDEXTENSION_METHOD_FLAG_NORMAL|GDEXTENSION_METHOD_FLAG_STATIC;
        m.call_func=invoke;m.ptrcall_func=invoke_ptr;
        m.has_return_value=1;m.return_value_info=&ret;
        FN(ClassdbRegisterExtensionClassMethod,"classdb_register_extension_class_method")(library,&class_name,&m);
    }
}
static void finish(void *data,GDExtensionInitializationLevel level) {
    if(level!=GDEXTENSION_INITIALIZATION_SCENE) return;
    stop();
    FN(ClassdbUnregisterExtensionClass,"classdb_unregister_extension_class")(library,&class_name);
}
__declspec(dllexport) GDExtensionBool twin_init(GDExtensionInterfaceGetProcAddress get,GDExtensionClassLibraryPtr lib,GDExtensionInitialization *init) {
    api=get;library=lib;init->minimum_initialization_level=GDEXTENSION_INITIALIZATION_SCENE;
    init->initialize=start;init->deinitialize=finish;init->userdata=NULL;
    return 1;
}
