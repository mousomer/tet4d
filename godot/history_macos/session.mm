// macOS-only adapter. No token is passed to a subprocess or stored in user://.
#import <Foundation/Foundation.h>
#import <Security/Security.h>
#import <LocalAuthentication/LocalAuthentication.h>
#include <godot_cpp/classes/ref_counted.hpp>
#include <godot_cpp/godot.hpp>

using namespace godot;

class Tet4DSession : public RefCounted {
    GDCLASS(Tet4DSession, RefCounted)
    String tenant;
    NSDictionary *query(const String &slot) const {
        LAContext *context = [LAContext new];
        context.interactionNotAllowed = YES;
        return @{(__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
                 (__bridge id)kSecAttrService: [NSString stringWithFormat:@"io.github.mousomer.tet4d.history.dev.%s", tenant.utf8().get_data()],
                 (__bridge id)kSecAttrAccount: [NSString stringWithUTF8String:slot.utf8().get_data()],
                 (__bridge id)kSecUseAuthenticationContext: context};
    }

protected:
    static void _bind_methods() {
        ClassDB::bind_method(D_METHOD("configure", "project"), &Tet4DSession::configure);
        ClassDB::bind_method(D_METHOD("save_refresh", "slot", "value"), &Tet4DSession::save_refresh);
        ClassDB::bind_method(D_METHOD("load_refresh", "slot"), &Tet4DSession::load_refresh);
        ClassDB::bind_method(D_METHOD("forget", "slot"), &Tet4DSession::forget);
    }

public:
    void configure(const String &project) { tenant = project; }
    // The caller supplies an opaque profile/owner slot. Errors never return data.
    bool save_refresh(const String &slot, const String &value) {
        @autoreleasepool {
            if (slot.is_empty() || value.is_empty()) return false;
            auto bytes = value.utf8();
            NSData *data = [NSData dataWithBytes:bytes.get_data() length:bytes.length()];
            NSDictionary *attributes = @{(__bridge id)kSecValueData: data};
            NSMutableDictionary *item = [query(slot) mutableCopy];
            OSStatus status = SecItemUpdate((__bridge CFDictionaryRef)item,
                                            (__bridge CFDictionaryRef)attributes);
            if (status != errSecItemNotFound) return status == errSecSuccess;
            [item removeObjectForKey:(__bridge id)kSecUseAuthenticationContext];
            [item addEntriesFromDictionary:attributes];
            item[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleWhenUnlockedThisDeviceOnly;
            return SecItemAdd((__bridge CFDictionaryRef)item, nullptr) == errSecSuccess;
        }
    }

    String load_refresh(const String &slot) const {
        @autoreleasepool {
            NSMutableDictionary *item = [query(slot) mutableCopy];
            item[(__bridge id)kSecReturnData] = @YES;
            CFTypeRef result = nullptr;
            if (SecItemCopyMatching((__bridge CFDictionaryRef)item, &result) != errSecSuccess) return {};
            NSData *data = CFBridgingRelease(result);
            return String::utf8(static_cast<const char *>(data.bytes), data.length);
        }
    }

    bool forget(const String &slot) {
        @autoreleasepool {
            OSStatus status = SecItemDelete((__bridge CFDictionaryRef)query(slot));
            return status == errSecSuccess || status == errSecItemNotFound;
        }
    }
};

static void initialize_session(ModuleInitializationLevel level) {
    if (level == MODULE_INITIALIZATION_LEVEL_SCENE) GDREGISTER_CLASS(Tet4DSession);
}

extern "C" GDExtensionBool GDE_EXPORT tet4d_history_init(
    GDExtensionInterfaceGetProcAddress address, GDExtensionClassLibraryPtr library,
    GDExtensionInitialization *initialization) {
    GDExtensionBinding::InitObject init(address, library, initialization);
    init.register_initializer(initialize_session);
    init.register_terminator([](ModuleInitializationLevel) {});
    init.set_minimum_library_initialization_level(MODULE_INITIALIZATION_LEVEL_SCENE);
    return init.init();
}
