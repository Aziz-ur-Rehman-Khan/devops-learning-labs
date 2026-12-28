# DELIBERATELY INSECURE: used by scan-examples.sh to show what the scanners catch.
FROM ubuntu:latest
RUN apt-get update && apt-get install -y curl wget netcat-traditional
ADD http://example.com/install.sh /install.sh
RUN chmod 777 /install.sh
ENV DB_PASSWORD=hunter2
EXPOSE 22
CMD /install.sh
