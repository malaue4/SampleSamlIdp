# frozen_string_literal: true

module Saml
  class MetadataController < ApplicationController
    def show
      metadata = site.generate_metadata

      doc = Nokogiri::XML::Builder.new(encoding: "UTF-8") do |builder|
        metadata.build_xml(builder)
      end.doc
      pi = Nokogiri::XML::ProcessingInstruction.new(doc, "xml-stylesheet", 'type="text/xsl" href="/saml-metadata.xsl"')
      doc.root.add_previous_sibling(pi)

      render xml: doc.to_xml
    end

    # @return [Site]
    def site
      @site ||= Site.first!
    end
  end
end
