#<-dceag-mh-b->
GENDEV=../Gen_Devices

SNR_CPPFLAGS ?= -DKDE_LMCE -DDEBUG -DTHREAD_LOG -DLOG_ALL_QUERIES
SNR_LDFLAGS ?= 

ROOT = ..
CXX = g++
CXXFLAGS = -Wall -fPIC -ggdb3
CPPFLAGS = -I$(ROOT) -I$(ROOT)/DCE -I/usr/include/mysql $(SNR_CPPFLAGS)
LDFLAGS = $(SNR_LDFLAGS) -L$(ROOT)/lib
BASELDLIBS = -lSerializeClass -lDCECommon -lPlutoUtils -lpthread

MYNAME = Advanced_IP_Camera
VERSION = 2.0.0
MYDEVTEMPLATEID = 2208mplateID

Gen_Dev_Files = $(GENDEV)/Advanced_IP_CameraBase.cpp
sources = Main.cpp Advanced_IP_Camera.cpp $(Gen_Dev_Files)
#<-dceag-mh-e->

CXXFLAGS += -DWITH_OPENSSL -UDEBUG
CPPFLAGS_SOAP =  -Ionvif -I/usr/share/gsoap -I/usr/share/gsoap/plugin -I/usr/share/gsoap/import -Iopenssl
CPPFLAGS += -Ionvif -I/usr/share/gsoap -I/usr/share/gsoap/plugin -I/usr/share/gsoap/import -Iopenssl
LDFLAGS +=
XTRALDLIBS = -lcurl -lmysqlclient -lgsoap++ -lgsoapssl++ -lssl -lcrypto

Gen_Dev_Files +=
sources += EventMethod.cpp CameraDevice.cpp OnvifDevice.cpp URLAccessDevice.cpp onvif/soapDeviceBindingProxy.cpp onvif/soapPTZBindingProxy.cpp onvif/soapMediaBindingProxy.cpp onvif/soapC.cpp gsoap/duration.cpp gsoap/struct_timeval.cpp gsoap/wsseapi.cpp gsoap/mecevp.cpp gsoap/wsaapi.cpp gsoap/smdevp.cpp

gsoap/duration.cpp:
	mkdir -p gsoap && cp /usr/share/gsoap/custom/duration.c gsoap/duration.cpp

# revival/2204: gSOAP 2.8.117 wsse/wsu map xsd__dateTime to struct timeval
gsoap/struct_timeval.cpp:
	mkdir -p gsoap && cp /usr/share/gsoap/custom/struct_timeval.c gsoap/struct_timeval.cpp

gsoap/wsseapi.cpp:
	mkdir -p gsoap && cp /usr/share/gsoap/plugin/wsseapi.* gsoap/.

gsoap/wsaapi.cpp:
	mkdir -p gsoap && cp /usr/share/gsoap/plugin/wsaapi.c gsoap/wsaapi.cpp

gsoap/mecevp.cpp:
	mkdir -p gsoap && cp /usr/share/gsoap/plugin/mecevp.c gsoap/mecevp.cpp

gsoap/smdevp.cpp:
	mkdir -p gsoap && cp /usr/share/gsoap/plugin/smdevp.c gsoap/smdevp.cpp

gsoap/%.o:
	$(CXX) -c $(CPPFLAGS_SOAP) $(CXXFLAGS) $< -o $@ gsoap/$*.cpp

bin: #onvif

#<-dceag-mf-b->
LDLIBS = $(XTRALDLIBS) $(BASELDLIBS)

whattodo:
	@echo "type 'make bin', 'make so' or 'make all'"

all: bin so

bin: Advanced_IP_Camera

so: Advanced_IP_Camera.so

Advanced_IP_Camera.so: $(sources:.cpp=.o)
	$(CXX) -shared -o $(MYNAME).so $(call cpath,$+) $(LDFLAGS) $(LDLIBS)
	cp $@ ../bin
	chmod +x post_make.sh
	./post_make.sh $@

Advanced_IP_Camera: $(sources:.cpp=.o)
	$(CXX) -o $(MYNAME) $(call cpath,$+) $(LDFLAGS) $(LDLIBS)
	cp $@ ../bin
	./post_make.sh $@

clean: clean-recursive
	rm -f $(call cpath,$(sources:.cpp=.o) $(sources:.cpp=.d)) Advanced_IP_Camera.bin Advanced_IP_Camera.so >/dev/null

package:
	chmod +x make_package.sh
	./make_package.sh $(MYNAME) $(VERSION) $(MYDEVTEMPLATEID)

include $(ROOT)/PlutoUtils/make.rules
ifeq (,$(findstring clean, $(MAKECMDGOALS)))
-include $(sources:.cpp=.d)
endif
#<-dceag-mf-e->

# needs gsoap >=2.8.16
onvif-get:
	wsdl2h -P -x -I/usr/share/gsoap/WS -o onvif/onvif.h https://www.onvif.org/ver10/device/wsdl/devicemgmt.wsdl https://www.onvif.org/ver20/ptz/wsdl/ptz.wsdl https://www.onvif.org/ver10/media/wsdl/media.wsdl
	sed -i '/#import "wsa5\.h"/a#import "wsse.h"' onvif/onvif.h

# revival/2204: generate from the onvif.h kept in the tree (offline, reproducible);
# run "make onvif-get" by hand to refresh onvif.h from onvif.org.
onvif-gen:
	soapcpp2 -j -C -I/usr/share/gsoap -I/usr/share/gsoap/import -d onvif -i onvif/onvif.h

onvif: onvif-gen
